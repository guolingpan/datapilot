from __future__ import annotations

import logging
from functools import lru_cache

from backend.agent.runtime_base import ChatRuntime
from backend.agent.runtime_legacy import LegacyChatRuntime
from backend.config import get_settings

logger = logging.getLogger(__name__)


@lru_cache
def get_chat_runtime() -> ChatRuntime:
    settings = get_settings()
    runtime = (settings.agent_runtime or "legacy").strip().lower()

    if runtime == "langgraph":
        try:
            from backend.graph.runtime import LangGraphChatRuntime

            return LangGraphChatRuntime()
        except Exception as exc:
            if settings.agent_runtime_fallback_to_legacy:
                logger.warning(
                    "Failed to initialize LangGraph runtime, falling back to legacy: %s",
                    exc,
                )
                return LegacyChatRuntime()
            raise

    return LegacyChatRuntime()


def reset_chat_runtime_cache() -> None:
    get_chat_runtime.cache_clear()
