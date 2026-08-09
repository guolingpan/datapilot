"""
Agent Orchestrator — the "brain" of the system.

Responsibilities:
  1. Classify user intent: nl2sql / lineage / incident / chat / ...
  2. Route to the matching registered Skill
  3. Emit structured SSE events throughout the processing pipeline
  4. Persist messages to session store

Architecture:
  Skills are registered as BaseSkill subclasses. The orchestrator discovers
  them from backend.agent.skills.ALL_SKILLS and builds an intent → skill map.
  Adding a new skill only requires creating a new file in skills/ and adding
  it to ALL_SKILLS — no changes needed in this file.
"""
from __future__ import annotations

import asyncio
import json
import logging
import time
from typing import AsyncGenerator, Dict, List, Optional
from uuid import uuid4

from openai import AsyncOpenAI

from backend.agent.base_skill import BaseSkill
from backend.agent.intent_router import normalize_intent, resolve_intent_from_mode, resolve_intent_from_rules
from backend.agent.prompts import INTENT_CLASSIFICATION_PROMPT
from backend.agent.skills import ALL_SKILLS
from backend.agent.experts import get_expert
from backend.config import get_settings
from backend.db.session_store import SessionStore, get_session_store
from backend.db.starrocks import StarRocksDB, get_starrocks
from backend.models.session import Message
from backend.models.sse_event import (
    DoneData,
    ErrorData,
    SSEEventType,
    ThinkingData,
    make_sse_message,
)
from backend.services.openlineage_service import OpenLineageService, get_openlineage_service
from backend.services.vanna_service import VannaService, get_vanna_service

logger = logging.getLogger(__name__)


# These skills may return SQL query rows, aggregate values, or evidence derived
# from enterprise data. Their conversations must not be forwarded to the
# external LLM used by the optional memory extraction feature.
_MEMORY_BLOCKED_INTENTS = frozenset({"nl2sql", "analysis", "expert_analysis"})


def is_memory_extraction_allowed(intent: str) -> bool:
    """Return whether a completed skill response may enter LLM memory extraction."""
    return intent.strip().lower() not in _MEMORY_BLOCKED_INTENTS


def resolve_execution_intent(
    intent: str,
    *,
    expert: bool = False,
    expert_id: Optional[str] = None,
) -> str:
    """Apply the explicit Standard/Expert boundary after intent resolution."""
    resolved_expert = get_expert(expert_id)
    if resolved_expert and resolved_expert.id == "starrocks_dwm":
        return "dwm_expert"
    if (expert or expert_id) and intent == "analysis":
        return "expert_analysis"
    return intent


class AgentOrchestrator:
    """
    Stateless orchestrator. One instance per application.
    Session state is managed by SessionStore.
    Skills are registered at init time and dispatched by intent string.
    """

    def __init__(
        self,
        vanna: Optional[VannaService] = None,
        starrocks: Optional[StarRocksDB] = None,
        store: Optional[SessionStore] = None,
        openlineage: Optional[OpenLineageService] = None,
    ) -> None:
        self._vanna = vanna or get_vanna_service()
        self._starrocks = starrocks or get_starrocks()
        self._store = store or get_session_store()
        self._openlineage = openlineage or get_openlineage_service()
        self._settings = get_settings()

        # Direct OpenAI client for intent classification (async — avoids blocking event loop)
        self._llm = AsyncOpenAI(
            api_key=self._settings.llm_api_key,
            base_url=self._settings.llm_base_url,
        )

        # ── Skill registry ───────────────────────────────────────────────
        self._skills: Dict[str, BaseSkill] = {}
        shared_deps = dict(
            vanna=self._vanna,
            starrocks=self._starrocks,
            store=self._store,
            settings=self._settings,
            llm=self._llm,  # shared async client — avoids per-skill instantiation
        )
        for skill_cls in ALL_SKILLS:
            skill = skill_cls(**shared_deps)
            self._skills[skill.intent] = skill
            logger.debug("Registered skill: %s", skill.intent)

        # Fallback skill (always "chat")
        self._fallback_intent = "chat"

        # Background task set — prevents GC of fire-and-forget tasks
        self._background_tasks: set[asyncio.Task] = set()

    @property
    def registered_intents(self) -> List[str]:
        """Return list of registered intent strings (for testing / inspection)."""
        return list(self._skills.keys())

    # ── Public entry point ────────────────────────────────────────────────

    async def chat_stream(
        self, session_id: str, user_message: str, mode: Optional[str] = None,
        user_id: Optional[str] = None, expert: bool = False,
        expert_id: Optional[str] = None, expert_context: Optional[dict] = None,
    ) -> AsyncGenerator[str, None]:
        """
        Main async generator. Yields raw SSE strings.

        Args:
            session_id: Session identifier
            user_message: User's message
            mode: Processing mode (analytics, dw_modeling, dw_requirement, etc.)
            user_id: User identifier (optional; if not provided, session_id is used as fallback)

        Usage in FastAPI:
            return EventSourceResponse(orchestrator.chat_stream(sid, msg, user_id=uid))
        """
        # 1. Persist user message
        user_msg = Message(
            id=str(uuid4()),
            session_id=session_id,
            role="user",
            content=user_message,
        )
        await self._store.add_message(user_msg)

        # 2. Load context window
        context = await self._store.get_context_window(session_id)
        context_messages = [
            {"role": m.role, "content": m.content}
            for m in context[:-1]  # exclude the just-added user message
        ]

        # 3. Dispatch
        full_response = ""
        intent = "chat"
        try:
            async for chunk in self._dispatch(
                user_message, context_messages, session_id, mode=mode, user_id=user_id,
                expert=expert,
                expert_id=expert_id,
                expert_context=expert_context,
            ):
                yield chunk
                # Track intent from done event
                if '"intent"' in chunk:
                    try:
                        data = json.loads(chunk.split("data: ", 1)[1])
                        intent = data.get("intent", "chat")
                    except Exception as exc:
                        logger.debug("intent extraction from SSE chunk failed: %s", exc)
                full_response += chunk

        except Exception as exc:
            logger.exception("Orchestrator error: %s", exc)
            yield make_sse_message(SSEEventType.ERROR, ErrorData(message=str(exc)))
            yield make_sse_message(SSEEventType.DONE, DoneData(intent=intent))

        # 4. Persist assistant response summary
        summary = None
        try:
            summary = _extract_text_response(full_response)
            if summary:
                assistant_msg = Message(
                    id=str(uuid4()),
                    session_id=session_id,
                    role="assistant",
                    content=summary,
                )
                await self._store.add_message(assistant_msg)
        except Exception as exc:
            logger.warning("Failed to persist assistant message: %s", exc)

        # 5. Non-blocking memory extraction (Phase 1).
        # Data-query and analysis responses can contain enterprise facts, so
        # they are excluded at the orchestration boundary rather than relying
        # on brittle text redaction.
        # Use real user_id if provided; otherwise fall back to session_id
        effective_user_id = user_id or session_id
        try:
            if not is_memory_extraction_allowed(intent):
                logger.info(
                    "Memory extraction skipped for data-bearing intent=%s | session=%s",
                    intent,
                    session_id,
                )
                return
            task = asyncio.create_task(
                self._extract_memory_async(
                    user_message=user_message,
                    assistant_message=summary or full_response,
                    session_id=session_id,
                    user_id=effective_user_id,
                ),
                name=f"memory_extract_{session_id}",
            )
            # Keep a strong reference so GC doesn't kill the task mid-flight
            self._background_tasks.add(task)
            task.add_done_callback(self._background_tasks.discard)
        except Exception as exc:
            logger.debug("Memory extraction task creation failed (non-blocking): %s", exc)

    # ── Dispatch ──────────────────────────────────────────────────────────

    async def _dispatch(
        self,
        user_message: str,
        context: List[dict],
        session_id: str,
        mode: Optional[str] = None,
        user_id: Optional[str] = None,
        expert: bool = False,
        expert_id: Optional[str] = None,
        expert_context: Optional[dict] = None,
    ) -> AsyncGenerator[str, None]:
        """Classify intent and route to the matching skill."""

        t_start = time.monotonic()
        yield make_sse_message(SSEEventType.THINKING, ThinkingData(text="正在分析您的问题..."))

        intent, classification_error = await self.resolve_intent(user_message, mode=mode)
        t_intent = time.monotonic()
        logger.info(
            "[Step:intent] intent=%s | mode=%s | 耗时=%.2fs | session=%s",
            intent, mode or "analytics", time.monotonic() - t_intent, session_id
        )

        if classification_error:
            yield make_sse_message(SSEEventType.ERROR, ErrorData(message=classification_error))
            yield make_sse_message(SSEEventType.DONE, DoneData(intent="error"))
            return

        async for chunk in self.execute_resolved_intent(
            intent=intent,
            user_message=user_message,
            context=context,
            session_id=session_id,
            user_id=user_id,
            expert=expert,
            expert_id=expert_id,
            expert_context=expert_context,
        ):
            yield chunk

        logger.info(
            "[Step:total] 总耗时=%.2fs | session=%s",
            time.monotonic() - t_start, session_id
        )

        yield make_sse_message(SSEEventType.DONE, DoneData(intent=intent))

    async def resolve_intent(
        self,
        user_message: str,
        mode: Optional[str] = None,
    ) -> tuple[str, Optional[str]]:
        forced_intent = resolve_intent_from_mode(mode)
        if forced_intent:
            return forced_intent, None
        rule_intent = resolve_intent_from_rules(user_message)
        if rule_intent:
            logger.info("[Intent] rule matched → %s", rule_intent)
            return rule_intent, None
        return await self._classify_intent(user_message)

    async def execute_resolved_intent(
        self,
        *,
        intent: str,
        user_message: str,
        context: List[dict],
        session_id: str,
        user_id: Optional[str] = None,
        expert: bool = False,
        expert_id: Optional[str] = None,
        expert_context: Optional[dict] = None,
    ) -> AsyncGenerator[str, None]:
        # A real expert owns its execution flow. The classified intent remains
        # useful for ordinary sessions, but DWM questions always enter the
        # evidence-first DWM pipeline.
        execution_intent = resolve_execution_intent(
            intent, expert=expert, expert_id=expert_id,
        )
        normalized_intent = normalize_intent(
            execution_intent, self._skills.keys(), self._fallback_intent,
        )
        skill = self._skills.get(normalized_intent) or self._skills[self._fallback_intent]

        t_skill = time.monotonic()
        logger.info("[Step:skill_start] skill=%s | session=%s | user=%s", normalized_intent, session_id, user_id or session_id)
        from backend.agent.base_skill import expert_mode_context
        expert_enabled = bool(expert or expert_id)
        scoped_context = list(context)
        expert_definition = get_expert(expert_id)
        if expert_id:
            if expert_definition is None:
                logger.warning("Unknown expert_id=%s; using generic expert policy", expert_id)
            scoped_context.append({
                "role": "system",
                "content": expert_definition.system_prompt(expert_context) if expert_definition else (
                    f"当前专家身份：{expert_id}。"
                    f"领域上下文：{json.dumps(expert_context or {}, ensure_ascii=False)}。"
                    "回答必须限定在该领域，并区分事实、推断和缺失信息。"
                ),
            })
        token = expert_mode_context.set(expert_enabled)
        try:
            async for chunk in skill.handle(
                question=user_message,
                context=scoped_context,
                session_id=session_id,
                user_id=user_id or session_id,
                expert=expert_enabled,
                expert_id=expert_id,
                expert_context=expert_context or {},
            ):
                yield chunk
        finally:
            expert_mode_context.reset(token)

        logger.info(
            "[Step:skill_done] skill=%s | 耗时=%.2fs | session=%s",
            normalized_intent, time.monotonic() - t_skill, session_id
        )

    # ── Intent classification ─────────────────────────────────────────────

    async def _classify_intent(self, user_message: str) -> tuple[str, Optional[str]]:
        """Call Qwen to classify intent. Returns intent plus optional friendly error."""
        messages = [
            {"role": "system", "content": INTENT_CLASSIFICATION_PROMPT},
            {"role": "user", "content": user_message},
        ]
        intent_model = self._settings.llm_intent_model or self._settings.llm_model
        try:
            response = await self._llm.chat.completions.create(
                model=intent_model,
                messages=messages,
                temperature=0.0,
                max_tokens=200,
            )
            response = response.choices[0].message.content
            if not response:
                logger.warning("[Intent] model returned empty/None content, using fallback")
                return self._fallback_intent, None
            logger.info("[Intent] raw=%r → normalized=%s", response,
                        normalize_intent(response, self._skills.keys(), self._fallback_intent))
            intent = normalize_intent(response, self._skills.keys(), self._fallback_intent)
            return intent, None
        except Exception as exc:
            logger.warning("Intent classification failed: %s", exc)
            return self._fallback_intent, BaseSkill._friendly_llm_error(exc)

    # ── Memory extraction (Phase 1) ────────────────────────────────────────

    async def _extract_memory_async(
        self,
        user_message: str,
        assistant_message: str,
        session_id: str,
        user_id: Optional[str] = None,
    ) -> None:
        """
        Async memory extraction (non-blocking, fire-and-forget).

        This runs after the chat response is sent to the client.
        Errors are logged but don't affect the user's response.

        Args:
            user_message: User's input message
            assistant_message: Assistant's response
            session_id: Session identifier
            user_id: User identifier (defaults to session_id if not provided)
        """
        try:
            # Import here to avoid circular dependencies
            from backend.services.memory import MemoryExtractionLLM, MemoryValueChecker
            from backend.db.memory_models import get_memory_db_manager

            # Check if content is worth extracting
            if not MemoryValueChecker.should_extract(user_message, is_assistant=False):
                logger.debug("User message filtered by value checker, skipping extraction")
                return

            # Reuse the shared async LLM client (avoids per-call instantiation)
            llm_client = self._llm
            extractor = MemoryExtractionLLM(llm_client, self._settings.llm_model)

            # Extract memories
            conversation_history = [
                {"role": "user", "content": user_message},
                {"role": "assistant", "content": assistant_message},
            ]
            effective_user_id = user_id or session_id
            memories = await extractor.extract_memories(
                conversation_history=conversation_history,
                user_id=effective_user_id,
            )

            if not memories:
                logger.debug(f"No memories extracted for session {session_id} / user {effective_user_id}")
                return

            logger.info(f"Extracted {len(memories)} memories for user {effective_user_id} (session {session_id})")

            # Write each memory through dedup → persist pipeline
            from backend.services.memory import MemoryDeduplicator, MemoryWriter, MemoryWritePipeline
            from backend.db.memory_models import get_memory_db_manager
            from backend.services.qdrant_service import get_qdrant_client
            from sqlalchemy.ext.asyncio import AsyncSession

            qdrant = get_qdrant_client()
            if qdrant is None:
                logger.warning("Qdrant not available, skipping memory write")
                return

            memory_db = get_memory_db_manager()
            written = 0
            async with AsyncSession(memory_db.engine) as db_session:
                deduplicator = MemoryDeduplicator(
                    qdrant_client=qdrant,
                    llm_client=llm_client,
                    model=self._settings.llm_model,
                    collection_name=self._settings.qdrant_collection,
                )
                writer = MemoryWriter(
                    db_session=db_session,
                    qdrant_client=qdrant,
                    collection_name=self._settings.qdrant_collection,
                )
                pipeline = MemoryWritePipeline(
                    db_session=db_session,
                    qdrant_client=qdrant,
                    deduplicator=deduplicator,
                    writer=writer,
                )

                for mem in memories:
                    # Generate embedding for this memory
                    try:
                        emb_resp = await llm_client.embeddings.create(
                            model="text-embedding-3-small",
                            input=mem.content,
                        )
                        embedding = emb_resp.data[0].embedding
                    except Exception as emb_exc:
                        logger.warning(f"Embedding failed for memory, skipping: {emb_exc}")
                        continue

                    state = await pipeline.write_memory(
                        memory=mem,
                        embedding=embedding,
                        user_id=effective_user_id,
                        session_id=session_id,
                    )
                    if state.succeeded:
                        written += 1
                        logger.debug(
                            f"Memory written: id={state.written_memory_id} "
                            f"decision={state.dedup_decision} "
                            f"type={mem.memory_type} importance={mem.importance_score:.1f}"
                        )
                    else:
                        logger.debug(f"Memory skipped/failed: {state.dedup_decision} — {state.execute_error or state.dedup_error}")

            logger.info(f"Memory write done: {written}/{len(memories)} persisted for user {effective_user_id}")

        except ImportError as e:
            logger.debug(f"Memory extraction module not available: {e}")
        except Exception as e:
            logger.warning(f"Memory extraction error (non-blocking): {e}", exc_info=False)


# ── Utility ──────────────────────────────────────────────────────────────────

def _extract_text_response(raw_sse: str) -> str:
    """
    Pull the first 'thinking' event text from raw SSE output to use as
    the stored assistant message summary.
    """
    import re
    matches = re.findall(r'data: ({.*?"text".*?})', raw_sse)
    texts = []
    for m in matches:
        try:
            texts.append(json.loads(m).get("text", ""))
        except Exception:
            pass
    return " ".join(t for t in texts if t)[:2000]


# ── Singleton ────────────────────────────────────────────────────────────────

_orchestrator_instance: Optional[AgentOrchestrator] = None


def get_orchestrator() -> AgentOrchestrator:
    global _orchestrator_instance
    if _orchestrator_instance is None:
        _orchestrator_instance = AgentOrchestrator()
    return _orchestrator_instance
