"""
结构化日志 + Request-ID 关联。

- ``request_id_var`` contextvar：由 RequestIdMiddleware 在请求入口注入，
  RequestIdFilter 自动把它附加到每条日志记录（含 SSE 长连接内的日志）。
- 两种输出格式：``text``（人类可读，默认）/ ``json``（生产聚合，LOG_FORMAT=json）。
- 纯 ASGI 中间件实现：不缓冲响应体，对 SSE 流零影响。
"""
from __future__ import annotations

import json
import logging
import sys
import uuid
from contextvars import ContextVar

REQUEST_ID_HEADER = "x-request-id"
REQUEST_ID_MAX_LEN = 64

# 请求级关联 ID；请求外（启动/定时任务）为 "-"
request_id_var: ContextVar[str] = ContextVar("request_id", default="-")


def get_request_id() -> str:
    """当前上下文中的 request id（请求外返回 "-"）。"""
    return request_id_var.get()


class RequestIdFilter(logging.Filter):
    """把 contextvar 中的 request_id 注入日志记录（挂在 handler 上，
    对子 logger 传播上来的记录同样生效）。"""

    def filter(self, record: logging.LogRecord) -> bool:
        record.request_id = request_id_var.get()  # type: ignore[attr-defined]
        return True


TEXT_FORMAT = "%(asctime)s [%(levelname)s] [%(request_id)s] %(name)s: %(message)s"


class JsonFormatter(logging.Formatter):
    """单行 JSON 日志，便于 ELK / Loki 聚合。"""

    def format(self, record: logging.LogRecord) -> str:
        payload = {
            "ts": self.formatTime(record, "%Y-%m-%dT%H:%M:%S%z"),
            "level": record.levelname,
            "logger": record.name,
            "request_id": getattr(record, "request_id", "-"),
            "message": record.getMessage(),
        }
        if record.exc_info:
            payload["exc"] = self.formatException(record.exc_info)
        return json.dumps(payload, ensure_ascii=False)


def setup_logging(level: str = "INFO", fmt: str = "text") -> None:
    """配置根 logger：替换已有 handler，避免重复输出。"""
    root = logging.getLogger()
    for h in list(root.handlers):
        root.removeHandler(h)

    handler = logging.StreamHandler(sys.stdout)
    if fmt == "json":
        handler.setFormatter(JsonFormatter())
    else:
        handler.setFormatter(logging.Formatter(TEXT_FORMAT, datefmt="%Y-%m-%d %H:%M:%S"))
    handler.addFilter(RequestIdFilter())

    root.addHandler(handler)
    root.setLevel(getattr(logging, level.upper(), logging.INFO))

    # 压制第三方噪音
    logging.getLogger("httpx").setLevel(logging.WARNING)
    logging.getLogger("httpcore").setLevel(logging.WARNING)


class RequestIdMiddleware:
    """纯 ASGI 中间件：读取/生成 X-Request-ID，写入 contextvar 并回写响应头。"""

    def __init__(self, app):
        self.app = app

    async def __call__(self, scope, receive, send):
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        # 提取入站 request id（不存在则生成）
        rid = ""
        for key, value in scope.get("headers", []):
            if key == REQUEST_ID_HEADER.encode("latin-1"):
                rid = value.decode("latin-1").strip()
                break
        # 只允许可打印 ASCII，防日志注入；过长截断
        rid = "".join(ch for ch in rid if 32 < ord(ch) < 127)[:REQUEST_ID_MAX_LEN]
        if not rid:
            rid = uuid.uuid4().hex[:16]

        token = request_id_var.set(rid)

        async def send_with_request_id(message):
            if message["type"] == "http.response.start":
                headers = list(message.get("headers", []))
                headers.append((REQUEST_ID_HEADER.encode("latin-1"), rid.encode("latin-1")))
                message = {**message, "headers": headers}
            await send(message)

        try:
            await self.app(scope, receive, send_with_request_id)
        finally:
            request_id_var.reset(token)
