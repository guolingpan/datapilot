from __future__ import annotations

from typing import Any, Dict, List, Optional, TypedDict


class UIEvent(TypedDict, total=False):
    type: str
    text: str
    message: str
    code: str
    intent: str
    payload: Dict[str, Any]


class GraphState(TypedDict, total=False):
    session_id: str
    user_id: str
    mode: Optional[str]
    user_message: str
    context_messages: List[Dict[str, str]]
    intent: str
    ui_events: List[UIEvent]
    final_answer: str
    error: str
    done_intent: str
