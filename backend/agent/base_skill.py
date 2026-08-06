"""
BaseSkill — abstract base class for all orchestrator skills.

Each skill handles one intent type (nl2sql, lineage, incident, chat, etc.).
Skills are registered in the AgentOrchestrator via a simple dict mapping.
"""
from __future__ import annotations

import asyncio
import logging
import time
from contextvars import ContextVar
from abc import ABC, abstractmethod
from typing import Any, AsyncGenerator, Dict, List, Optional

from openai import AsyncOpenAI, Timeout as OpenAITimeout

from backend.config import Settings, get_settings
from backend.db.memory_models import get_memory_db_manager
from backend.db.session_store import SessionStore, get_session_store
from backend.db.starrocks import StarRocksDB, get_starrocks
from backend.models.sse_event import (
    SSEEventType,
    ThinkingData,
    ErrorData,
    make_sse_message,
)
from backend.services.vanna_service import VannaService, get_vanna_service

logger = logging.getLogger(__name__)
expert_mode_context: ContextVar[bool] = ContextVar("expert_mode", default=False)


class BaseSkill(ABC):
    """
    Abstract base for all orchestrator skills.

    Subclasses must define:
      - intent:  the intent string this skill handles (e.g. "nl2sql")
      - handle:  async generator that yields SSE event strings
    """

    intent: str  # set by subclass

    def __init__(
        self,
        *,
        vanna: Optional[VannaService] = None,
        starrocks: Optional[StarRocksDB] = None,
        store: Optional[SessionStore] = None,
        settings: Optional[Settings] = None,
        llm: Optional[AsyncOpenAI] = None,
    ) -> None:
        self._vanna = vanna or get_vanna_service()
        self._starrocks = starrocks or get_starrocks()
        self._store = store or get_session_store()
        self._settings = settings or get_settings()
        self._llm = llm or AsyncOpenAI(
            api_key=self._settings.llm_api_key,
            base_url=self._settings.llm_base_url,
            timeout=OpenAITimeout(
                connect=10.0,
                read=float(self._settings.llm_timeout),
                write=10.0,
                pool=5.0,
            ),
        )

    @abstractmethod
    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        """
        Process the user question and yield SSE event strings.

        Args:
            question:   user's message text
            context:    prior conversation turns [{"role": ..., "content": ...}, ...]
            session_id: current session id (needed by some skills for learning etc.)
            **kwargs:   skill-specific parameters
        """
        ...  # pragma: no cover
        # Make this a valid async generator
        if False:  # type: ignore[unreachable]
            yield ""

    # ── Shared helpers available to all skills ────────────────────────────

    async def _call_llm(
        self,
        messages: List[Dict[str, str]],
        *,
        temperature: float = 0.7,
        max_tokens: Optional[int] = None,
        use_memory: bool = False,
        session_id: Optional[str] = None,
        model: Optional[str] = None,
    ) -> str:
        """
        Call LLM using AsyncOpenAI. Returns text.

        Args:
            messages: Chat messages
            temperature: Model temperature
            max_tokens: Max output tokens
            use_memory: If True, retrieve and inject relevant memories into system prompt (Phase 2)
            session_id: Session ID for memory retrieval (used as user_id)

        Returns: LLM response text
        """
        t0 = time.monotonic()
        selected_model = model or (
            self._settings.llm_expert_model
            if expert_mode_context.get() and self._settings.llm_expert_model
            else self._settings.llm_model
        )
        logger.info(
            "[LLM] 开始调用 | session=%s | model=%s | msgs=%d",
            session_id or "N/A", selected_model, len(messages)
        )

        # Prepare messages for injection
        messages_to_use = messages

        # Phase 2: Transparent memory injection
        if use_memory and session_id:
            try:
                messages_to_use = await self._inject_memory_into_messages(
                    messages=messages,
                    session_id=session_id,
                )
            except Exception as e:
                logger.warning(f"Memory injection failed (non-blocking): {e}")
                # Fallback to original messages if injection fails
                messages_to_use = messages

        kwargs: Dict[str, Any] = {
            "model": selected_model,
            "messages": messages_to_use,
            "temperature": temperature,
        }
        if max_tokens is not None:
            kwargs["max_tokens"] = max_tokens

        try:
            response = await asyncio.wait_for(
                self._llm.chat.completions.create(**kwargs),
                timeout=self._settings.llm_timeout + 5,  # 应用层兜底比 SDK timeout 多 5s
            )
            elapsed = time.monotonic() - t0
            logger.info(
                "[LLM] 调用完成 | 耗时=%.2fs | session=%s",
                elapsed, session_id or "N/A"
            )
            return response.choices[0].message.content or ""
        except asyncio.TimeoutError:
            elapsed = time.monotonic() - t0
            logger.error(
                "[LLM] 调用超时 | 耗时=%.2fs | 配置=%ds",
                elapsed, self._settings.llm_timeout
            )
            raise LLMError(
                f"AI 响应超时（已等待 {self._settings.llm_timeout}s）。"
                "建议：点击中止按钮后重新发送，或换一个更简短的问题。"
            )
        except Exception as exc:
            raise LLMError(self._friendly_llm_error(exc)) from exc

    async def _call_llm_stream(
        self,
        messages: List[Dict[str, str]],
        *,
        temperature: float = 0.7,
        max_tokens: Optional[int] = None,
    ):
        """
        Stream LLM tokens via AsyncOpenAI stream=True.
        Yields text chunks as they arrive.
        Falls back to a single-shot call if the endpoint doesn't support streaming.
        """
        from typing import AsyncGenerator as _AG
        kwargs: Dict[str, Any] = {
            "model": (
                self._settings.llm_expert_model
                if expert_mode_context.get() and self._settings.llm_expert_model
                else self._settings.llm_model
            ),
            "messages": messages,
            "temperature": temperature,
            "stream": True,
        }
        if max_tokens is not None:
            kwargs["max_tokens"] = max_tokens

        try:
            stream = await self._llm.chat.completions.create(**kwargs)
            async for chunk in stream:
                delta = chunk.choices[0].delta
                if delta.content:
                    yield delta.content
        except Exception as exc:
            # Some proxies don't support streaming — fall back to blocking call
            logger.warning("[LLM] stream=True failed (%s), falling back to blocking call", exc)
            text = await self._call_llm(messages, temperature=temperature, max_tokens=max_tokens)
            yield text

    async def _inject_memory_into_messages(
        self,
        messages: List[Dict[str, str]],
        session_id: str,
    ) -> List[Dict[str, str]]:
        """
        Retrieve relevant memories and inject into system prompt.

        Args:
            messages: Original messages
            session_id: Session ID (used as user_id for memory retrieval)

        Returns: Messages with memory-enriched system prompt
        """
        try:
            from sqlalchemy.ext.asyncio import AsyncSession
            from backend.services.memory import (
                MemoryRetriever,
                MemoryPromptInjector,
            )

            # Extract user question from messages
            user_question = ""
            for msg in messages:
                if msg.get("role") == "user":
                    user_question = msg.get("content", "")
                    break

            if not user_question:
                return messages

            # Generate embedding for query
            embedding = await self._generate_embedding(user_question)
            if not embedding:
                return messages

            # Retrieve memories
            memory_db = get_memory_db_manager()
            async with AsyncSession(memory_db.engine) as session:
                retriever = MemoryRetriever(session, self._qdrant_client)
                retrieved = await retriever.retrieve(
                    query=user_question,
                    embedding=embedding,
                    user_id=session_id,
                    top_k=5,
                )

                if not retrieved:
                    logger.debug(f"No memories retrieved for session {session_id}")
                    return messages

                # Inject memories into system prompt
                injector = MemoryPromptInjector()
                original_system_prompt = ""

                # Find existing system prompt
                for msg in messages:
                    if msg.get("role") == "system":
                        original_system_prompt = msg.get("content", "")
                        break

                # Build memory-aware system prompt
                enhanced_prompt = injector.build_memory_aware_system_prompt(
                    base_prompt=original_system_prompt,
                    memories=retrieved,
                    available_tokens=500,
                    add_memory_instructions=True,
                )

                # Rebuild messages with enhanced system prompt
                result = []
                system_replaced = False

                for msg in messages:
                    if msg.get("role") == "system" and not system_replaced:
                        result.append({
                            "role": "system",
                            "content": enhanced_prompt,
                        })
                        system_replaced = True
                    else:
                        result.append(msg)

                # If no system prompt existed, insert one
                if not system_replaced:
                    result.insert(0, {
                        "role": "system",
                        "content": enhanced_prompt,
                    })

                logger.debug(
                    f"Injected {len(retrieved)} memories for session {session_id}: "
                    f"{injector.create_memory_summary(retrieved)}"
                )

                return result

        except Exception as e:
            logger.warning(f"Memory injection error: {e}", exc_info=False)
            return messages

    async def _generate_embedding(self, text: str) -> Optional[List[float]]:
        """
        Generate embedding for text (text-embedding-3-small via OpenAI).

        Returns: Embedding vector [1536] or None on error
        """
        try:
            response = await self._llm.embeddings.create(
                model="text-embedding-3-small",
                input=text,
            )
            return response.data[0].embedding
        except Exception as e:
            logger.debug(f"Embedding generation failed: {e}")
            return None

    @property
    def _qdrant_client(self):
        """Return the process-level singleton Qdrant client."""
        from backend.services.qdrant_service import get_qdrant_client
        return get_qdrant_client()

    @staticmethod
    def _friendly_llm_error(exc: Exception) -> str:
        """将 LLM API 原始异常翻译为可读的中文提示，包含排查建议。"""
        raw = str(exc).lower()

        if "404" in raw:
            return (
                "LLM 接口返回 404 — 模型地址或模型名称配置有误。\n\n"
                "排查步骤：\n"
                "1. 检查 LLM_BASE_URL：末尾不要带 /chat/completions（SDK 会自动拼接）\n"
                "   正确示例：https://api.example.com/v1\n"
                "   错误示例：https://api.example.com/v1/chat/completions\n"
                "2. 检查 LLM_MODEL：不要带注释（# 后面的内容会被当作模型名传出去）\n"
                "   正确示例：gemini-2.0-flash\n"
                "   错误示例：gemini-2.0-flash #备注\n"
                "3. 修改 backend/.env 后重启后端服务生效。"
            )
        if "401" in raw or "403" in raw or "unauthorized" in raw or "forbidden" in raw:
            return (
                "LLM 接口鉴权失败（401/403）— API Key 无效或已过期。\n\n"
                "排查步骤：\n"
                "1. 检查 backend/.env 中的 LLM_API_KEY 是否填写正确\n"
                "2. 确认该 Key 对当前模型（LLM_MODEL）有访问权限\n"
                "3. 修改后重启后端服务生效。"
            )
        if "429" in raw or "rate limit" in raw or "quota" in raw or "too many" in raw:
            return (
                "LLM 请求频率超限（429）— API 配额已用完或请求过于频繁。\n\n"
                "排查步骤：\n"
                "1. 稍等片刻后重试\n"
                "2. 检查 API 控制台的配额余量\n"
                "3. 如持续触发，可考虑降低并发或升级套餐。"
            )
        if "500" in raw or "502" in raw or "503" in raw or "service unavailable" in raw:
            return (
                "LLM 服务端异常（5xx）— 模型服务暂时不可用。\n\n"
                "排查步骤：\n"
                "1. 稍等 1-2 分钟后重试\n"
                "2. 检查模型服务商的状态页是否有故障公告\n"
                "3. 可临时切换到备用模型。"
            )
        if "connection" in raw or "connect" in raw or "network" in raw or "timeout" in raw or "timed out" in raw:
            return (
                "LLM 网络连接失败 — 无法访问模型接口。\n\n"
                "排查步骤：\n"
                "1. 检查 LLM_BASE_URL 域名是否可以从后端服务器访问\n"
                "2. 如需代理，确认后端环境的代理配置\n"
                "3. 运行 curl " + "检查网络连通性。"
            )
        if "model" in raw and ("not found" in raw or "does not exist" in raw):
            return (
                "模型不存在 — LLM_MODEL 配置的模型名称不被该接口支持。\n\n"
                "排查步骤：\n"
                "1. 确认 LLM_MODEL 的值在该 API 服务商支持的模型列表中\n"
                "2. 注意模型名区分大小写（如 gemini-2.0-flash 而非 Gemini-2.0-Flash）\n"
                "3. 修改 backend/.env 后重启后端服务生效。"
            )

        # 兜底：保留原始信息但格式化
        return f"LLM 调用失败：{exc}\n\n如需排查，请检查 backend/.env 中的 LLM_* 配置，修改后重启服务。"

    def _thinking(self, text: str) -> str:
        """Shorthand for emitting a thinking SSE event."""
        return make_sse_message(SSEEventType.THINKING, ThinkingData(text=text))

    def _error(self, message: str, code: Optional[str] = None) -> str:
        """Shorthand for emitting an error SSE event."""
        return make_sse_message(SSEEventType.ERROR, ErrorData(message=message, code=code))


class LLMError(RuntimeError):
    """LLM 调用失败，已翻译为用户可读消息。"""
