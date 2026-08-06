"""
Chat API — SSE streaming endpoint.

POST /api/chat/stream
  Body: { "session_id": "...", "message": "..." }
  Response: text/event-stream

The frontend consumes events:
  event: thinking      data: {"text": "..."}
  event: sql_generated data: {"sql": "...", "dialect": "starrocks"}
  event: query_result  data: {"columns": [...], "rows": [...], "total": N}
  event: chart_config  data: {"chart_type": "bar", "option": {...}}
  event: lineage_config data: {"nodes": [...], "edges": [...]}
  event: error         data: {"message": "..."}
  event: done          data: {"intent": "nl2sql"}

SSE 心跳（Heartbeat）：
  每隔 HEARTBEAT_INTERVAL 秒发送一行 ": heartbeat" 注释，防止 AWS ALB /
  云负载均衡器在 LLM 推理期间（静默 20–60s）因空闲超时主动断开 TCP 连接。
"""
from __future__ import annotations

import asyncio
import logging
from typing import AsyncGenerator

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import StreamingResponse

from backend.agent.runtime_selector import get_chat_runtime
from backend.api.auth import get_current_user_optional
from backend.config import get_settings
from backend.db.session_store import get_session_store
from backend.models.session import ChatRequest
from backend.models.sse_event import ErrorData, SSEEventType, make_sse_message

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/api/chat", tags=["chat"])

# 心跳间隔：每 15s 发一次 SSE 注释，低于常见云 LB 60s 空闲超时阈值
HEARTBEAT_INTERVAL = 15


@router.post("/stream")
async def chat_stream(
    req: ChatRequest,
    current_user: dict = Depends(get_current_user_optional),
):
    """
    SSE endpoint for streaming agent responses.

    The client should use EventSource or fetch with ReadableStream.
    心跳注释每 15s 自动发送，确保长时间 LLM 推理期间连接不被云 LB 断开。
    """
    store = get_session_store()

    # Validate session exists
    session = await store.get_session(req.session_id)
    if not session:
        raise HTTPException(status_code=404, detail=f"Session {req.session_id} not found")

    # JWT 用户优先；未登录时降级为前端传来的 user_id（兼容过渡期）
    effective_user_id = (
        current_user["user_id"] if current_user else getattr(req, "user_id", None)
    )

    chat_runtime = get_chat_runtime()

    async def generate() -> AsyncGenerator[bytes, None]:
        # 立即发送 SSE 注释，让连接立即有数据，防止代理缓冲
        yield b": stream\n\n"
        await asyncio.sleep(0)

        # 使用 Queue 合并"心跳"与"真实事件"两条流，保证事件顺序且不阻塞
        queue: asyncio.Queue[bytes | None] = asyncio.Queue()

        async def _heartbeat() -> None:
            """每 HEARTBEAT_INTERVAL 秒向队列写入一条 SSE 注释，防止空闲超时。"""
            try:
                while True:
                    await asyncio.sleep(HEARTBEAT_INTERVAL)
                    await queue.put(b": heartbeat\n\n")
            except asyncio.CancelledError:
                pass

        async def _stream() -> None:
            """将 orchestrator 生成的事件写入队列，完成后写入 None 哨兵。"""
            try:
                effective_mode = req.mode or session.mode
                settings = get_settings()

                # Python 3.11+ 使用 asyncio.timeout，3.10 需要改成 asyncio.wait_for
                try:
                    async with asyncio.timeout(settings.llm_stream_total_timeout):
                        async for chunk in chat_runtime.stream_chat(
                            req.session_id,
                            req.message,
                            mode=effective_mode,
                            user_id=effective_user_id,
                            expert=req.expert,
                            expert_id=req.expert_id or session.expert_id,
                            expert_context=req.expert_context or session.expert_context,
                        ):
                            await queue.put(chunk.encode("utf-8"))
                            await asyncio.sleep(0)  # 让出事件循环，确保每条事件立即下发
                except TimeoutError:
                    logger.error(
                        "Stream total timeout (%ds) | session=%s",
                        settings.llm_stream_total_timeout, req.session_id,
                    )
                    error_msg = make_sse_message(
                        SSEEventType.ERROR,
                        ErrorData(message=f"响应超时（>{settings.llm_stream_total_timeout}s），请重试。"),
                    )
                    await queue.put(error_msg.encode("utf-8"))
            except Exception as exc:
                logger.exception("Stream error: %s", exc)
                error_msg = make_sse_message(
                    SSEEventType.ERROR, ErrorData(message=str(exc))
                )
                await queue.put(error_msg.encode("utf-8"))
            finally:
                await queue.put(None)  # 哨兵：通知消费者流已结束

        hb_task = asyncio.create_task(_heartbeat())
        st_task = asyncio.create_task(_stream())

        try:
            while True:
                item = await queue.get()
                if item is None:
                    break
                yield item
        finally:
            hb_task.cancel()
            st_task.cancel()
            # 等待任务真正取消，避免 FastAPI 报 "Task was destroyed but pending"
            await asyncio.gather(hb_task, st_task, return_exceptions=True)

    return StreamingResponse(
        generate(),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "X-Accel-Buffering": "no",         # Disable nginx buffering
            "Connection": "keep-alive",
        },
    )
