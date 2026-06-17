from __future__ import annotations

from typing import AsyncGenerator, Optional

from langchain_openai import ChatOpenAI
from langgraph.graph import END, StateGraph

from backend.agent.runtime_base import ChatRuntime
from backend.config import get_settings
from backend.graph.adapters.sse_adapter import ui_event_to_sse
from backend.graph.nodes.chat_nodes import (
    bootstrap_chat_state,
    build_error_state,
    finalize_chat_result,
    generate_chat_response,
)
from backend.graph.state import GraphState


class LangGraphChatRuntime(ChatRuntime):
    def __init__(self) -> None:
        settings = get_settings()
        self._llm = ChatOpenAI(
            api_key=settings.llm_api_key,
            base_url=settings.llm_base_url,
            model=settings.llm_model,
            temperature=settings.llm_temperature,
            timeout=settings.llm_timeout,
        )
        self._graph = self._build_graph()

    def _build_graph(self):
        graph = StateGraph(GraphState)
        graph.add_node("generate_chat", self._generate_chat_node)
        graph.add_node("finalize", self._finalize_node)
        graph.set_entry_point("generate_chat")
        graph.add_edge("generate_chat", "finalize")
        graph.add_edge("finalize", END)
        return graph.compile()

    async def _generate_chat_node(self, state: GraphState) -> GraphState:
        return await generate_chat_response(state, self._llm)

    async def _finalize_node(self, state: GraphState) -> GraphState:
        return finalize_chat_result(state)

    async def stream_chat(
        self,
        session_id: str,
        user_message: str,
        mode: Optional[str] = None,
        user_id: Optional[str] = None,
    ) -> AsyncGenerator[str, None]:
        initial_state = bootstrap_chat_state(
            session_id=session_id,
            user_id=user_id or session_id,
            mode=mode,
            user_message=user_message,
            context_messages=[],
        )

        try:
            final_state = await self._graph.ainvoke(initial_state)
        except Exception as exc:
            final_state = build_error_state(initial_state, str(exc))

        for event in final_state.get("ui_events", []):
            yield ui_event_to_sse(event)
