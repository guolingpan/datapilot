from __future__ import annotations

from functools import lru_cache

from backend.agent.runtime_base import ChatRuntime
from backend.agent.runtime_legacy import LegacyChatRuntime


@lru_cache
def get_chat_runtime() -> ChatRuntime:
    """Standard mode always uses the deterministic Orchestrator + Skills runtime.

    LangGraph is intentionally scoped to Trusted NL2SQL orchestration and is
    reached through NL2SQLService, not used as a replacement chat runtime.
    """
    return LegacyChatRuntime()


def reset_chat_runtime_cache() -> None:
    get_chat_runtime.cache_clear()
