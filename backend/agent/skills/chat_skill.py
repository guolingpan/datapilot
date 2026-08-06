"""
Chat Skill — Streaming LLM response for general conversation.

SSE event flow:
  thinking(×1) → summary(×N token chunks) → done
"""
from __future__ import annotations

import logging
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill
from backend.agent.prompts import CHAT_SYSTEM_PROMPT
from backend.models.sse_event import SSEEventType, SummaryData, make_sse_message

logger = logging.getLogger(__name__)


class ChatSkill(BaseSkill):
    intent = "chat"

    async def handle(
        self,
        question: str,
        context: List[Dict[str, str]],
        session_id: str = "",
        **kwargs: Any,
    ) -> AsyncGenerator[str, None]:
        messages = [{"role": "system", "content": CHAT_SYSTEM_PROMPT}]
        messages.extend(context[-6:])
        messages.append({"role": "user", "content": question})

        # 只发一次 thinking，之后立即开始流式输出
        yield self._thinking("AI 正在思考，答案即将输出...")

        try:
            async for chunk in self._call_llm_stream(messages, temperature=0.7):
                if chunk:
                    yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text=chunk))
        except Exception as exc:
            logger.exception("ChatSkill stream error: %s", exc)
            yield self._error(f"生成失败，请重试。（{type(exc).__name__}）")
