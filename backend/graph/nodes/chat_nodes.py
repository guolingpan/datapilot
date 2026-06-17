from __future__ import annotations

from typing import Dict, List

from langchain_openai import ChatOpenAI

from backend.agent.prompts import CHAT_SYSTEM_PROMPT
from backend.graph.state import GraphState, UIEvent


def bootstrap_chat_state(
    *,
    session_id: str,
    user_id: str,
    mode: str | None,
    user_message: str,
    context_messages: List[Dict[str, str]],
) -> GraphState:
    return {
        "session_id": session_id,
        "user_id": user_id,
        "mode": mode,
        "user_message": user_message,
        "context_messages": context_messages,
        "intent": "chat",
        "ui_events": [
            {"type": "thinking", "text": "正在分析您的问题..."},
        ],
        "done_intent": "chat",
    }


async def generate_chat_response(state: GraphState, llm: ChatOpenAI) -> GraphState:
    messages: List[Dict[str, str]] = [{"role": "system", "content": CHAT_SYSTEM_PROMPT}]
    messages.extend(state.get("context_messages", [])[-6:])
    messages.append({"role": "user", "content": state.get("user_message", "")})

    response = await llm.ainvoke(messages)
    answer = getattr(response, "content", "") or ""
    ui_events = list(state.get("ui_events", []))
    ui_events.append({"type": "thinking", "text": answer})

    return {
        **state,
        "final_answer": answer,
        "ui_events": ui_events,
    }


def finalize_chat_result(state: GraphState) -> GraphState:
    ui_events = list(state.get("ui_events", []))
    ui_events.append({"type": "done", "intent": state.get("done_intent", "chat")})
    return {
        **state,
        "ui_events": ui_events,
    }


def build_error_state(state: GraphState, message: str) -> GraphState:
    ui_events = list(state.get("ui_events", []))
    ui_events.append({"type": "error", "message": message})
    ui_events.append({"type": "done", "intent": "error"})
    return {
        **state,
        "error": message,
        "ui_events": ui_events,
        "done_intent": "error",
    }
