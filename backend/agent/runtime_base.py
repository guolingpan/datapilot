from __future__ import annotations

from typing import AsyncGenerator, Protocol, Optional


class ChatRuntime(Protocol):
    async def stream_chat(
        self,
        session_id: str,
        user_message: str,
        mode: Optional[str] = None,
        user_id: Optional[str] = None,
        expert: bool = False,
    ) -> AsyncGenerator[str, None]: ...
