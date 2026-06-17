from __future__ import annotations

from typing import AsyncGenerator, Optional

from backend.agent.orchestrator import AgentOrchestrator, get_orchestrator
from backend.agent.runtime_base import ChatRuntime


class LegacyChatRuntime(ChatRuntime):
    def __init__(self, orchestrator: Optional[AgentOrchestrator] = None) -> None:
        self._orchestrator = orchestrator or get_orchestrator()

    async def stream_chat(
        self,
        session_id: str,
        user_message: str,
        mode: Optional[str] = None,
        user_id: Optional[str] = None,
        expert: bool = False,
    ) -> AsyncGenerator[str, None]:
        async for chunk in self._orchestrator.chat_stream(
            session_id,
            user_message,
            mode=mode,
            user_id=user_id,
            expert=expert,
        ):
            yield chunk
