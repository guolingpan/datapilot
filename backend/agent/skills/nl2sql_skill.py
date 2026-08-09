"""
NL2SQL Skill — Generate SQL → Validate → Execute → Lineage → Self-learn.

SSE event flow:
  thinking → sql_generated → thinking → query_result → summary → lineage_config → done
"""
from __future__ import annotations

import asyncio
import logging
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill, LLMError
from backend.models.sse_event import (
    LineageConfigData,
    QueryResultData,
    SqlGeneratedData,
    SummaryData,
    SSEEventType,
    make_sse_message,
)
from backend.services.lineage_service import (
    extract_select_lineage,
    lineage_events_to_g6,
    preprocess_sql,
)
from backend.services.openlineage_service import get_openlineage_service
from backend.services.sql_safety import extract_table_names, inject_limit_if_missing, is_readonly_sql
from backend.core.sql_dialect import EXECUTION_DIALECT
from backend.nl2sql import NL2SQLService
from backend.nl2sql.adapters import VannaSQLGenerator
from backend.nl2sql.result_summarizer import LocalResultSummarizer

logger = logging.getLogger(__name__)

MAX_RESULT_ROWS = 500
MAX_LINEAGE_ROWS = 100


def _user_friendly_sql_error(exc: Exception) -> str:
    if isinstance(exc, LLMError):
        return f"SQL 生成失败：{exc}"
    return f"SQL 生成失败：{exc}"


def _clean_starrocks_error(err: str) -> str:
    import re
    m = re.search(r"Detail message:\s*(.+?)\.?\s*$", err, re.IGNORECASE | re.DOTALL)
    if m:
        return m.group(1).strip()
    err = re.sub(r"^\d+\s*\(\d+\):\s*", "", err).strip()
    return err[:200]


def _quick_sql_syntax_check(sql: str) -> tuple[bool, str]:
    """快速语法检查（正则），返回 (is_valid, message)"""
    sql_upper = sql.upper().strip()

    # 检查：必须以 SELECT 开头
    if not sql_upper.startswith("SELECT"):
        return False, "SQL 必须以 SELECT 开头"

    # 检查：不能包含危险关键字
    dangerous = ["INSERT", "UPDATE", "DELETE", "DROP", "ALTER", "CREATE"]
    for kw in dangerous:
        if kw in sql_upper:
            return False, f"禁止执行 {kw} 操作"

    # 检查：基本语法（包含 FROM）
    if "FROM" not in sql_upper:
        return False, "SELECT 语句必须包含 FROM 子句"

    return True, "语法检查通过"


class NL2SQLSkill(BaseSkill):
    intent = "nl2sql"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        """Generate SQL → Validate Tables → Execute → Chart → Lineage."""

        # Step 1: use the same governed pipeline as Evaluation.
        yield self._thinking("正在解析指标、业务术语和候选表...")
        try:
            candidate = await NL2SQLService(
                generator=VannaSQLGenerator(self._vanna),
            ).generate(
                question,
                history=context,
                user_id=kwargs.get("user_id"),
                # Runtime keeps its database-aware heal below; avoid running
                # both offline and EXPLAIN heal strategies for one request.
                heal_once=False,
            )
        except Exception as exc:
            yield self._error(_user_friendly_sql_error(exc))
            return

        governed_context = candidate.context
        if governed_context.metrics:
            yield self._thinking(
                "已识别指标：" + "、".join(metric.display_name for metric in governed_context.metrics[:3])
            )
        if governed_context.tables:
            yield self._thinking(
                f"已找到 {len(governed_context.tables)} 个有 DDL 证据的候选表，正在生成 SQL..."
            )
        else:
            yield self._thinking("未命中已治理候选表，将严格限制为离线安全校验。")

        if candidate.rejected:
            yield self._error(candidate.rejection_reason or "当前请求不符合只读查询边界。")
            return

        sql = candidate.sql
        if not sql or sql.startswith("--"):
            yield self._thinking(sql or "无法根据当前信息生成 SQL，请提供更多表结构信息。")
            return

        if candidate.attempts > 1:
            yield self._thinking("初始 SQL 未通过统一校验，已完成一次自动修正。")

        yield make_sse_message(SSEEventType.SQL, SqlGeneratedData(sql=sql))

        # Step 2: Readonly check
        if not is_readonly_sql(sql):
            yield self._error("出于安全考虑，仅允许执行只读查询（SELECT/SHOW），当前 SQL 已被拒绝执行。")
            return

        sql = inject_limit_if_missing(sql, limit=MAX_RESULT_ROWS)

        # Step 3: Table validation + auto-heal
        sql, heal_chunks = await self._validate_and_heal_sql(sql, question, context)
        for chunk in heal_chunks:
            yield chunk
        if not sql:
            return

        # Step 4: EXPLAIN pre-validation + self-correction
        sql, explain_chunks = await self._explain_and_correct(sql, question, context)
        for chunk in explain_chunks:
            yield chunk
        if not sql:
            return

        # Step 5: Execute or Quick Syntax Check
        settings = self._settings
        offline_mode = settings.starrocks_offline_mode

        if offline_mode:
            # 离线模式：快速语法检查，不执行查询
            yield self._thinking("正在验证 SQL 语法...")
            is_valid, check_msg = _quick_sql_syntax_check(sql)
            if not is_valid:
                yield self._error(f"SQL 语法错误：{check_msg}")
                return

            yield self._thinking(check_msg)
            yield make_sse_message(
                SSEEventType.RESULT,
                QueryResultData(
                    columns=["notice"],
                    rows=[["[离线模式] SQL 语法有效，未执行查询。"]],
                    total=1,
                    truncated=False,
                ),
            )
            columns = []
            rows = []
        else:
            # 在线模式：先查 Redis 缓存，命中则跳过 DB 执行
            from backend.services.redis_service import get_cached_query_result, set_cached_query_result

            # get_cached_query_result 内部 _try_redis 吞掉所有异常，绝不外抛，无需再包一层
            cached = await get_cached_query_result(sql)

            if cached:
                logger.info("NL2SQL cache hit for sql hash")
                columns = cached["columns"]
                rows = cached["rows"]
                yield self._thinking("（已命中缓存）")
            else:
                yield self._thinking("正在 StarRocks 中执行查询...")
                try:
                    columns, rows = await self._starrocks.execute_query(sql, max_rows=MAX_RESULT_ROWS)
                    # 写缓存（fire-and-forget；set_cached_query_result 内部吞错，绝不外抛）
                    await set_cached_query_result(sql, columns, rows)
                except Exception as exc:
                    err = str(exc)
                    if "unknown table" in err.lower() or "doesn't exist" in err.lower():
                        err += (
                            "\n\n💡 提示：请调用 POST /api/lineage/training/auto-ddl "
                            "让系统自动学习真实 Schema 后重试。"
                        )
                    yield self._error(err)
                    return

            truncated = len(rows) >= MAX_RESULT_ROWS
            yield make_sse_message(
                SSEEventType.RESULT,
                QueryResultData(
                    columns=columns,
                    rows=rows[:200],
                    total=len(rows),
                    truncated=truncated,
                ),
            )

        # Step 6: Local-only result summary. Query values must never leave DataPilot.
        if columns and rows:
            yield self._thinking("正在本地生成查询摘要...")
            summary_text = LocalResultSummarizer().summarize(
                columns, rows, truncated=len(rows) >= MAX_RESULT_ROWS,
            )
            yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text=summary_text))

        # Step 7: SQL lineage
        yield self._thinking("正在解析 SQL 血缘���系...")
        try:
            from backend.models.lineage import WarehouseType
            processed = preprocess_sql(sql)
            select_event = extract_select_lineage(processed, EXECUTION_DIALECT, WarehouseType.REALTIME)
            if select_event:
                g6 = lineage_events_to_g6([select_event], include_columns=False)
                if g6.nodes:
                    yield make_sse_message(
                        SSEEventType.LINEAGE,
                        LineageConfigData(
                            nodes=[n.model_dump() for n in g6.nodes],
                            edges=[e.model_dump() for e in g6.edges],
                            target_table=g6.target_table,
                        ),
                    )
        except Exception as exc:
            logger.warning("Lineage extraction failed for generated SQL: %s", exc)

        # Step 8: Self-learning
        asyncio.create_task(self._learn(question, sql))

        # Step 9: OpenLineage emit
        openlineage = get_openlineage_service()
        if openlineage.enabled:
            asyncio.create_task(
                openlineage.emit_sql_event(
                    sql=sql,
                    question=question,
                    input_tables=list(extract_table_names(sql)),
                )
            )

    # ── EXPLAIN pre-validation + self-correction loop ────────────────────

    async def _explain_and_correct(
        self,
        sql: str,
        question: str,
        context: List[dict],
        max_retries: int = 2,
    ) -> tuple[str, list[str]]:
        chunks: list[str] = []
        current_sql = sql

        for attempt in range(max_retries + 1):
            try:
                ok, err_msg, explain_warnings = await self._starrocks.explain_query(current_sql)
            except Exception as exc:
                logger.warning("EXPLAIN skipped (StarRocks unreachable): %s", exc)
                return current_sql, chunks

            if ok:
                if attempt > 0:
                    chunks.append(self._thinking(f"SQL 已通过验证（第 {attempt + 1} 次修正后）。"))
                    chunks.append(make_sse_message(
                        SSEEventType.SQL, SqlGeneratedData(sql=current_sql),
                    ))

                for w in explain_warnings:
                    chunks.append(self._thinking(w))

                cross_join_blocked = any(
                    "笛卡尔积" in w or "CROSS JOIN" in w.upper()
                    for w in explain_warnings
                )
                if cross_join_blocked:
                    chunks.append(self._error(
                        "SQL 执行被阻断：检测到笛卡尔积（CROSS JOIN），"
                        "该查询可能导致极高的资源消耗。\n"
                        "请在 JOIN 条件中加入关联键（ON a.id = b.id）后重试。"
                    ))
                    return "", chunks

                return current_sql, chunks

            logger.info("EXPLAIN attempt %d/%d failed: %s", attempt + 1, max_retries + 1, err_msg[:200])

            if attempt == max_retries:
                chunks.append(self._error(
                    f"SQL 经过 {max_retries + 1} 次修正仍无法通过验证。\n"
                    f"最终错误：{_clean_starrocks_error(err_msg)}\n\n"
                    "💡 建议：调用 POST /api/lineage/training/auto-ddl 注入真实 Schema 后重试。"
                ))
                return "", chunks

            chunks.append(self._thinking(
                f"SQL 验证失败（{_clean_starrocks_error(err_msg)}），"
                f"正在自动修正（第 {attempt + 1}/{max_retries} 次）..."
            ))

            try:
                current_sql = await self._vanna.generate_sql_with_feedback(
                    question=question, prev_sql=current_sql, error_msg=err_msg, context=context,
                )
            except Exception as exc:
                chunks.append(self._error(f"自我纠错生成失败: {exc}"))
                return "", chunks

            if not current_sql or current_sql.startswith("--"):
                chunks.append(self._error("自我纠错后未生成有效 SQL，请尝试换一种提问方式。"))
                return "", chunks

            if not is_readonly_sql(current_sql):
                chunks.append(self._error("纠错后的 SQL 含写操作，已被安全机制拒绝。"))
                return "", chunks

        return current_sql, chunks

    # ── Table validation + schema self-healing ────────────────────────────

    async def _validate_and_heal_sql(
        self, sql: str, question: str, context: List[dict],
    ) -> tuple[str, list[str]]:
        chunks: list[str] = []

        table_names = extract_table_names(sql)
        if not table_names:
            return sql, chunks

        try:
            exist_map = await self._starrocks.check_tables_exist(table_names)
        except Exception as exc:
            logger.warning("Table existence check failed: %s", exc)
            return sql, chunks

        missing = [t for t, ok in exist_map.items() if not ok]
        if not missing:
            return sql, chunks

        logger.info("Missing tables: %s — starting auto-heal", missing)
        chunks.append(self._thinking(
            f"检测到 AI 生成了不存在的表名（{', '.join(missing)}），"
            f"正在自动从 StarRocks 加载真实 Schema 并重新生成 SQL..."
        ))

        try:
            ddl_map = await self._starrocks.get_all_ddls()
        except Exception as exc:
            chunks.append(self._error(
                f"表 {missing} 在 StarRocks 中不存在，且无法自动获取 Schema: {exc}。\n"
                "请确认表名拼写，或手动调用 POST /api/training/auto-ddl 注入 Schema 后重试。"
            ))
            return "", chunks

        if not ddl_map:
            chunks.append(self._error(
                f"StarRocks 中未找到任何表（数据库：{self._settings.starrocks_database}）。"
                "请检查 STARROCKS_DATABASE 配置是否正确。"
            ))
            return "", chunks

        chunks.append(self._thinking(f"已获取 {len(ddl_map)} 张真实表的 DDL，正在注入知识库..."))
        trained = await self._vanna.batch_train_ddl(list(ddl_map.values()))
        logger.info("Auto-heal: trained %d DDLs", trained)

        chunks.append(self._thinking("Schema 注入完成，正在重新生成更准确的 SQL..."))
        try:
            new_sql = await self._vanna.generate_sql(question, context)
        except Exception as exc:
            chunks.append(self._error(f"重新生成 SQL 失败: {exc}"))
            return "", chunks

        if not new_sql or new_sql.startswith("--"):
            chunks.append(self._error(
                "即使注入了真实 Schema，仍无法生成有效 SQL。"
                f"您的数仓中有这些表可查询：{', '.join(list(ddl_map.keys())[:10])} 等。"
                "请用更具体的表名重新提问。"
            ))
            return "", chunks

        new_sql = new_sql.strip()
        chunks.append(make_sse_message(
            SSEEventType.SQL, SqlGeneratedData(sql=new_sql),
        ))

        if not is_readonly_sql(new_sql):
            chunks.append(self._error("重生成的 SQL 包含写操作，已被安全机制拒绝。"))
            return "", chunks

        logger.info("Auto-heal successful. New SQL: %.200s", new_sql[:200])
        return new_sql, chunks

    # ── Self-learning ────────────────────────────────────────────────────

    async def _learn(self, question: str, sql: str) -> None:
        try:
            await self._vanna.train_sql(question, sql)
        except Exception as exc:
            logger.debug("Self-learning failed (non-critical): %s", exc)
