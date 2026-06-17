"""
Chat Skill — Direct LLM response for general conversation.

SSE event flow:
  thinking(×N, every 3s) → summary → done
"""
from __future__ import annotations

import asyncio
import logging
from typing import Any, AsyncGenerator, Dict, List

from backend.agent.base_skill import BaseSkill, LLMError
from backend.agent.prompts import CHAT_SYSTEM_PROMPT
from backend.models.sse_event import SSEEventType, SummaryData, make_sse_message

logger = logging.getLogger(__name__)

_THINKING_STAGES = [
    "正在分析问题，理解数仓上下文...",
    "正在检索相关数据结构信息...",
    "AI 正在深度思考，请稍候...",
    "正在整理分析结果...",
]
_HEARTBEAT_SEC = 3.0
_SLOW_WARN_SEC  = 20   # 超过此时间提示"响应较慢"
_ABORT_HINT_SEC = 40   # 超过此时间提示可以中止重试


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

        expert = kwargs.get("expert", False)
        model = None
        if expert and self._settings.llm_expert_model:
            model = self._settings.llm_expert_model

        # Run LLM as background task, emit thinking heartbeat while waiting
        llm_task = asyncio.create_task(self._call_llm(messages, temperature=0.7, model=model))
        t_start = asyncio.get_event_loop().time()

        stage = 0
        while not llm_task.done():
            elapsed = asyncio.get_event_loop().time() - t_start

            if elapsed < _SLOW_WARN_SEC:
                msg = _THINKING_STAGES[stage % len(_THINKING_STAGES)]
            elif elapsed < _ABORT_HINT_SEC:
                msg = f"模型响应较慢（已等待 {int(elapsed)}s），仍在生成中，请稍候..."
            else:
                msg = f"响应耗时较长（已等待 {int(elapsed)}s），可点击右侧 ■ 中止后重新发送"

            yield self._thinking(msg)
            stage += 1
            try:
                await asyncio.wait_for(asyncio.shield(llm_task), timeout=_HEARTBEAT_SEC)
                break   # finished within heartbeat window
            except asyncio.TimeoutError:
                continue  # still running, loop → next thinking message
            except Exception:
                break   # task raised; let llm_task.result() re-raise below

        try:
            answer = llm_task.result()
        except LLMError as exc:
            yield self._error(str(exc))
            return
        except Exception as exc:
            logger.exception("ChatSkill unexpected error: %s", exc)
            yield self._error(f"系统内部错误，请稍后重试。（{type(exc).__name__}）")
            return

        yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text=answer))
