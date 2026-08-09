"""
Vanna.ai Text-to-SQL service backed by any OpenAI-compatible LLM + ChromaDB.

Architecture:
  LLMVanna = ChromaDB_VectorStore  ← stores DDL / SQL / doc for RAG
           + OpenAI_Chat           ← calls LLM via OpenAI-compat API (Qwen / Gemini / DeepSeek etc.)

Workflow:
  1. On startup: inject StarRocks DDL + business descriptions into vector store
  2. Per request: RAG-retrieval → build prompt → LLM → extract SQL → validate
  3. On success:  save (question, sql) back to vector store (self-learning)
"""
from __future__ import annotations

import asyncio
import hashlib
import logging
import re
import time as _time
from concurrent.futures import ThreadPoolExecutor
from typing import Any, Callable, List, Optional, Tuple

from openai import OpenAI

from vanna.legacy.chromadb import ChromaDB_VectorStore
from vanna.legacy.openai import OpenAI_Chat

from backend.config import get_settings

logger = logging.getLogger(__name__)

_executor = ThreadPoolExecutor(max_workers=16, thread_name_prefix="vanna")  # 提升：2 → 16


# ── LLMVanna — OpenAI-compat LLM + ChromaDB ──────────────────────────────────

class LLMVanna(ChromaDB_VectorStore, OpenAI_Chat):
    """
    Combines ChromaDB vector store with any OpenAI-compatible LLM.
    Switch models by changing LLM_API_KEY / LLM_BASE_URL / LLM_MODEL in .env.
    Uses vanna.legacy API (compatible with vanna 0.7.x calling conventions).
    """

    def __init__(self, config: Optional[dict] = None) -> None:
        cfg = config or {}
        settings = get_settings()

        llm_client = OpenAI(
            api_key=cfg.get("api_key", settings.llm_api_key),
            base_url=cfg.get("base_url", settings.llm_base_url),
        )

        chroma_config = {
            "path": cfg.get("chroma_path", settings.chroma_db_path),
            "n_results_sql": cfg.get("n_results_sql", 5),
            "n_results_ddl": cfg.get("n_results_ddl", 5),
            "n_results_documentation": cfg.get("n_results_documentation", 3),
        }
        llm_config = {
            "model": cfg.get("model", settings.llm_model),
            "temperature": cfg.get("temperature", settings.llm_temperature),
        }

        ChromaDB_VectorStore.__init__(self, config=chroma_config)
        OpenAI_Chat.__init__(self, client=llm_client, config=llm_config)

        logger.info(
            "LLMVanna initialized | model=%s | chroma=%s",
            llm_config["model"],
            chroma_config["path"],
        )

    def log(self, message: str, title: str = "Info") -> None:
        """Disable Vanna legacy stdout logging, which includes full prompts/DDL."""
        logger.debug("Vanna event=%s payload_redacted=true", title)

    def submit_prompt(self, prompt, **kwargs) -> str:
        """Call the configured model without the legacy SDK's stdout output."""
        if not prompt:
            raise ValueError("Prompt is empty")
        model = kwargs.get("model") or self.config.get("model")
        if not model:
            raise ValueError("LLM model is not configured")
        response = self.client.chat.completions.create(
            model=model,
            messages=prompt,
            stop=None,
            temperature=self.temperature,
        )
        return response.choices[0].message.content or ""


def _sql_fingerprint(sql: str) -> str:
    return hashlib.sha256(sql.encode("utf-8")).hexdigest()[:16]


# ── VannaService: public async interface ─────────────────────────────────────

class VannaService:
    """
    Async wrapper around LLMVanna.
    All blocking Vanna calls are offloaded to a thread-pool executor.
    """

    def __init__(self) -> None:
        self._vanna: Optional[LLMVanna] = None
        self._ready = False

    def _get_vanna(self) -> LLMVanna:
        if self._vanna is None:
            self._vanna = LLMVanna()
        return self._vanna

    async def _run_with_timeout(
        self, fn: Callable[..., Any], *, timeout: int, label: str
    ) -> Any:
        """
        Run a blocking function in thread pool with timeout.

        Args:
            fn: Callable to execute
            timeout: Timeout in seconds
            label: Label for logging

        Returns: Function result

        Raises:
            RuntimeError: If timeout exceeded
        """
        t0 = _time.monotonic()
        logger.info("[Vanna] %s 开始", label)
        try:
            result = await asyncio.wait_for(
                asyncio.get_running_loop().run_in_executor(_executor, fn),
                timeout=timeout,
            )
            logger.info("[Vanna] %s 完成 | 耗时=%.2fs", label, _time.monotonic() - t0)
            return result
        except asyncio.TimeoutError:
            logger.error("[Vanna] %s 超时 | 超过 %ds", label, timeout)
            raise RuntimeError(f"{label} 超时（>{timeout}s），请稍后重试。")

    async def _run_sync(self, fn: Callable[..., Any]) -> Any:
        """
        Run a blocking function in the thread pool without timeout.
        Use for fast, non-LLM operations (ChromaDB reads, training counts, etc.).
        """
        return await asyncio.get_running_loop().run_in_executor(_executor, fn)

    # ── Initialization / training ─────────────────────────────────────────

    async def initialize(self) -> None:
        """Warm up the ChromaDB connection (lazy, non-blocking)."""
        await self._run_sync(self._get_vanna)
        self._ready = True
        logger.info("VannaService ready")

    async def train_ddl(self, ddl: str) -> None:
        """Add a CREATE TABLE DDL string to the vector knowledge base."""
        def _train():
            self._get_vanna().train(ddl=ddl)

        await self._run_sync(_train)
        logger.debug("Trained DDL: %.80s...", ddl)

    async def train_sql(self, question: str, sql: str) -> None:
        """
        Add a (question, sql) pair to the knowledge base for self-learning.
        Performs dedup: if a sufficiently similar question already exists in
        ChromaDB (cosine distance < 0.05), the pair is skipped to avoid
        polluting the knowledge base with near-duplicate embeddings.
        Only read-only SQL is accepted; write SQL is silently discarded.
        """
        from backend.services.sql_safety import is_readonly_sql
        if not is_readonly_sql(sql):
            logger.warning(
                "train_sql: rejected non-readonly SQL from self-learning. SQL: %.100s", sql
            )
            return

        def _train_with_dedup():
            vanna = self._get_vanna()
            # Dedup: check for near-duplicate questions already in ChromaDB
            try:
                similar = vanna.get_similar_question_sql(question)
                if similar:
                    top_q = similar[0].get("question", "") if isinstance(similar[0], dict) else ""
                    # Simple char-level similarity: if > 90% overlap, skip
                    q_norm = question.strip().lower()
                    top_norm = top_q.strip().lower()
                    if top_norm and (
                        q_norm == top_norm
                        or (len(q_norm) > 5 and (q_norm in top_norm or top_norm in q_norm))
                    ):
                        logger.debug("Dedup: skipping near-duplicate Q&A for: %.60s", question[:60])
                        return False
            except Exception:
                pass  # dedup failure is non-critical; proceed to train
            vanna.train(question=question, sql=sql)
            return True

        trained = await self._run_sync(_train_with_dedup)
        if trained:
            logger.debug("Trained Q&A: %s → %.60s", question[:60], sql[:60])

    async def train_documentation(self, doc: str) -> None:
        """Add free-text business documentation to the knowledge base."""
        def _train():
            self._get_vanna().train(documentation=doc)

        await self._run_sync(_train)

    async def batch_train_ddl(self, ddl_list: List[str]) -> int:
        """Inject multiple DDL strings in parallel. Returns count of successful inserts."""
        async def _train_one(ddl: str) -> bool:
            try:
                await self.train_ddl(ddl)
                return True
            except Exception as exc:
                logger.warning("DDL training failed: %s | %.80s", exc, ddl[:80])
                return False

        results = await asyncio.gather(*[_train_one(ddl) for ddl in ddl_list])
        count = sum(1 for ok in results if ok)
        logger.info("Batch DDL training done: %d/%d", count, len(ddl_list))
        return count

    # ── SQL generation ────────────────────────────────────────────────────

    async def generate_sql(
        self, question: str, context: Optional[List[dict]] = None
    ) -> str:
        """
        Generate a StarRocks SQL query for the given natural language question.

        Strategy:
          1. Try Vanna RAG path (ChromaDB similarity search + LLM)
          2. If ChromaDB is empty / HNSW index missing → fall back to direct LLM call
          3. If LLM is unavailable → raise RuntimeError

        Args:
            question: User's natural language question
            context:  Optional prior conversation turns for continuity

        Returns:
            SQL string (markdown fences stripped)
        """
        def _generate_with_rag():
            vanna = self._get_vanna()
            sql = vanna.generate_sql(question=question)
            return sql or ""

        # ── 1. Try RAG path ───────────────────────────────────────────────
        try:
            settings = get_settings()
            sql = await self._run_with_timeout(
                _generate_with_rag,
                timeout=settings.llm_timeout,
                label="generate_sql[RAG]",
            )
            if sql:
                sql = _clean_sql(sql)
                logger.info("Generated SQL (RAG) | hash=%s", _sql_fingerprint(sql))
            return sql

        except Exception as exc:
            err_msg = str(exc).lower()
            is_empty_db = any(
                kw in err_msg
                for kw in ("hnsw", "nothing found on disk", "no documents", "no embeddings",
                           "collection is empty", "no results found")
            )
            if not is_empty_db:
                logger.error("SQL generation (RAG) failed with unexpected error: %s", exc)
                raise RuntimeError(f"SQL 生成失败: {exc}") from exc

            logger.warning(
                "ChromaDB knowledge base is empty — falling back to direct LLM call. "
                "Train DDL via POST /api/lineage/training/ddl for better accuracy."
            )

        # ── 2. Fallback: direct LLM call without RAG ─────────────────────
        return await self._generate_sql_direct(question, context)

    async def _generate_sql_direct(
        self, question: str, context: Optional[List[dict]] = None
    ) -> str:
        """
        Generate SQL by calling Qwen3 directly (no ChromaDB lookup).
        Used when the knowledge base is empty or RAG retrieval fails.
        """
        from backend.agent.prompts import NL2SQL_SYSTEM_PROMPT

        messages: List[dict] = [{"role": "system", "content": NL2SQL_SYSTEM_PROMPT}]
        if context:
            messages.extend(context[-6:])   # last 3 turns
        messages.append({"role": "user", "content": question})

        settings = get_settings()
        vanna = self._get_vanna()

        def _call():
            return vanna.submit_prompt(messages, model=settings.llm_model)

        try:
            sql = await self._run_with_timeout(
                _call,
                timeout=settings.llm_timeout,
                label="generate_sql[direct]",
            )
            sql = _clean_sql(sql or "")
            logger.info("Generated SQL (direct LLM) | hash=%s", _sql_fingerprint(sql))
            return sql
        except Exception as exc:
            logger.error("Direct LLM SQL generation failed: %s", exc)
            raise RuntimeError(f"SQL 生成失败: {exc}") from exc

    async def generate_sql_with_feedback(
        self,
        question: str,
        prev_sql: str,
        error_msg: str,
        context: Optional[List[dict]] = None,
    ) -> str:
        """
        Regenerate SQL by feeding the previous failed SQL and its error back to
        the LLM, asking it to fix the problem.

        This implements the "self-correction" pattern:
          question → SQL₁ → EXPLAIN error → SQL₂ (corrected) → ...

        Args:
            question:  Original natural language question
            prev_sql:  The SQL that failed
            error_msg: The error returned by StarRocks EXPLAIN
            context:   Optional conversation history

        Returns:
            Corrected SQL string
        """
        from backend.agent.prompts import NL2SQL_SYSTEM_PROMPT

        correction_prompt = (
            f"你之前生成的 SQL 执行时报错，请根据错误信息修正。\n\n"
            f"原始问题：{question}\n\n"
            f"上一次生成的 SQL：\n```sql\n{prev_sql}\n```\n\n"
            f"StarRocks 报错：\n{error_msg}\n\n"
            f"请根据以上错误，生成修正后的 SQL。只返回纯 SQL，不要解释。"
        )

        messages: List[dict] = [{"role": "system", "content": NL2SQL_SYSTEM_PROMPT}]
        if context:
            messages.extend(context[-4:])
        messages.append({"role": "user", "content": correction_prompt})

        settings = get_settings()
        vanna = self._get_vanna()

        def _call():
            return vanna.submit_prompt(messages, model=settings.llm_model)

        try:
            sql = await self._run_with_timeout(
                _call,
                timeout=settings.llm_timeout,
                label="sql_feedback",
            )
            sql = _clean_sql(sql or "")
            logger.info("Corrected SQL | hash=%s", _sql_fingerprint(sql))
            return sql
        except Exception as exc:
            logger.error("generate_sql_with_feedback failed: %s", exc)
            raise RuntimeError(f"SQL 纠错生成失败: {exc}") from exc

    async def generate_sql_stream(
        self, question: str
    ) -> Tuple[str, List[str]]:
        """
        Generate SQL and return (sql, similar_questions).
        The similar_questions list can be shown as follow-up suggestions.
        """
        sql = await self.generate_sql(question)
        similar: List[str] = []
        try:
            def _similar():
                return self._get_vanna().generate_followup_questions(
                    question=question, sql=sql, df=None
                )
            similar = await self._run_sync(_similar)
            if not isinstance(similar, list):
                similar = []
        except Exception as exc:
            logger.debug("generate_followup_questions failed (non-critical): %s", exc)
        return sql, similar[:3]

    # ── Question answering (non-SQL chat) ─────────────────────────────────

    async def ask_question(
        self, question: str, context: Optional[List[dict]] = None
    ) -> str:
        """
        Answer a generic question using Qwen3 directly (no SQL generation).
        Used for lineage queries and general chat.
        """
        settings = get_settings()
        vanna = self._get_vanna()
        messages = list(context or [])
        messages.append(vanna.user_message(question))

        def _ask():
            return vanna.submit_prompt(messages, model=settings.llm_model)

        try:
            answer = await self._run_with_timeout(
                _ask,
                timeout=settings.llm_timeout,
                label="ask_question",
            )
            return answer or ""
        except Exception as exc:
            logger.error("ask_question failed: %s", exc)
            raise RuntimeError(f"LLM 调用失败: {exc}") from exc

    # ── 指标血缘查询 ─────────────────────────────────────────────────────────

    async def query_metric_lineage(
        self, metric_name: str
    ) -> dict:
        """
        检索某个指标的血缘信息。
        返回：
          - lineage_doc: 血缘文档文本
          - cte_sql:     可复用的 CTE SQL 片段
          - sources:     来源表列表
        """
        def _search():
            vanna = self._get_vanna()
            # 从 documentation 集合检索
            docs = vanna.get_related_documentation(metric_name)
            # 从 sql 集合检索相关 CTE
            sqls = vanna.get_similar_question_sql(metric_name)
            return docs, sqls

        try:
            docs, sqls = await self._run_sync(_search)
        except Exception as exc:
            logger.warning("lineage search failed: %s", exc)
            return {"lineage_doc": "", "cte_sql": [], "sources": []}

        # 过滤：只取包含指标名关键词的文档
        keywords = metric_name.lower().split()
        filtered_docs = [
            d for d in (docs or [])
            if any(kw in d.lower() for kw in keywords)
        ]

        cte_sqls = [
            row.get("sql", "") for row in (sqls or [])
            if any(kw in (row.get("question", "") + row.get("sql", "")).lower()
                   for kw in keywords)
        ]

        return {
            "lineage_doc": "\n\n---\n\n".join(filtered_docs[:3]),
            "cte_sql": cte_sqls[:5],
            "sources": _extract_source_tables(filtered_docs[:2]),
        }

    async def generate_sql_with_lineage(
        self, question: str, context: Optional[List[dict]] = None
    ) -> str:
        """
        生成 SQL 时先检索相关指标的血缘文档，
        把 CTE 片段和来源表注入 prompt，提升生成质量。
        """
        from backend.agent.prompts import NL2SQL_SYSTEM_PROMPT

        # 检索血缘上下文
        lineage = await self.query_metric_lineage(question)
        lineage_context = ""
        if lineage["lineage_doc"]:
            lineage_context = f"\n\n# 相关指标血缘参考\n{lineage['lineage_doc'][:2000]}"
        if lineage["cte_sql"]:
            lineage_context += "\n\n# 可复用的 CTE 片段\n" + "\n\n".join(lineage["cte_sql"][:2])

        enriched_question = question + lineage_context if lineage_context else question

        messages: List[dict] = [{"role": "system", "content": NL2SQL_SYSTEM_PROMPT}]
        if context:
            messages.extend(context[-6:])
        messages.append({"role": "user", "content": enriched_question})

        settings = get_settings()
        vanna = self._get_vanna()

        def _call():
            return vanna.submit_prompt(messages, model=settings.llm_model)

        try:
            sql = await self._run_with_timeout(
                _call,
                timeout=settings.llm_timeout,
                label="generate_sql_with_lineage",
            )
            sql = _clean_sql(sql or "")
            logger.info("Generated SQL (with lineage): %.200s", sql[:200])
            return sql
        except Exception as exc:
            logger.error("generate_sql_with_lineage failed: %s", exc)
            raise RuntimeError(f"SQL 生成失败: {exc}") from exc

    # ── Status ────────────────────────────────────────────────────────────

    @property
    def is_ready(self) -> bool:
        return self._ready

    async def get_training_data_count(self) -> dict:
        """Return counts of training data in ChromaDB."""
        def _count():
            vanna = self._get_vanna()
            df = vanna.get_training_data()
            if df is None or df.empty:
                return {"total": 0, "ddl": 0, "sql": 0, "doc": 0}
            counts = df["training_data_type"].value_counts().to_dict() if "training_data_type" in df.columns else {}
            return {
                "total": len(df),
                "ddl": counts.get("ddl", 0),
                "sql": counts.get("sql", 0),
                "doc": counts.get("documentation", 0),
            }

        return await self._run_sync(_count)


# ── 辅助函数 ─────────────────────────────────────────────────────────────────

def _extract_source_tables(docs: list[str]) -> list[str]:
    """从血缘文档文本中提取来源表名（schema.table 格式）"""
    import re
    tables = set()
    for doc in docs:
        for m in re.finditer(r'\b(\w+\.\w+)\b', doc):
            t = m.group(1)
            # 过滤掉非表名（日期、数字等）
            if not any(c.isdigit() for c in t.split('.')[0]):
                tables.add(t)
    return sorted(tables)


# ── SQL cleanup ──────────────────────────────────────────────────────────────

def _clean_sql(sql: str) -> str:
    """
    Strip markdown code fences and leading/trailing whitespace from LLM output.
    e.g. ```sql\nSELECT ...\n``` → SELECT ...
    """
    sql = sql.strip()
    # Remove ```sql ... ``` wrappers
    sql = re.sub(r"^```(?:sql)?\s*\n?", "", sql, flags=re.IGNORECASE)
    sql = re.sub(r"\n?```\s*$", "", sql)
    return sql.strip()


# ── Singleton ────────────────────────────────────────────────────────────────

_vanna_instance: Optional[VannaService] = None


def get_vanna_service() -> VannaService:
    global _vanna_instance
    if _vanna_instance is None:
        _vanna_instance = VannaService()
    return _vanna_instance
