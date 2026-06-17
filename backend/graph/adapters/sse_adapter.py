from __future__ import annotations

from backend.models.sse_event import (
    DoneData,
    ErrorData,
    SSEEventType,
    ThinkingData,
    make_sse_message,
)
from backend.graph.state import UIEvent


def ui_event_to_sse(event: UIEvent) -> str:
    event_type = (event.get("type") or "").strip().lower()

    if event_type == "thinking":
        return make_sse_message(
            SSEEventType.THINKING,
            ThinkingData(text=event.get("text", "")),
        )

    if event_type == "error":
        return make_sse_message(
            SSEEventType.ERROR,
            ErrorData(message=event.get("message", "系统异常"), code=event.get("code")),
        )

    if event_type == "done":
        return make_sse_message(
            SSEEventType.DONE,
            DoneData(intent=event.get("intent")),
        )

    # 未知事件统一降级为 thinking，避免破坏现有前端协议
    return make_sse_message(
        SSEEventType.THINKING,
        ThinkingData(text=event.get("text", "")),
    )
