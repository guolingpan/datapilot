from __future__ import annotations

from typing import Any, AsyncGenerator, Protocol, Optional


class ChatRuntime(Protocol):
    async def stream_chat(
        self,
        session_id: str,
        user_message: str,
        mode: Optional[str] = None,
        user_id: Optional[str] = None,
        expert: bool = False,
        expert_id: Optional[str] = None,
        expert_context: Optional[dict[str, Any]] = None,
    ) -> AsyncGenerator[str, None]: ...
