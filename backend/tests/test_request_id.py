"""
RequestIdMiddleware + 结构化日志 测试。

覆盖：
- request id 生成 / 回显 / 清洗（防日志注入）
- contextvar 在处理函数内可见、请求结束后复位
- RequestIdFilter 把 request_id 注入日志记录
- JsonFormatter 输出合法 JSON
- main.app 已注册中间件
"""
from __future__ import annotations

import json
import logging

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient

from backend.core.logging_config import (
    JsonFormatter,
    RequestIdFilter,
    RequestIdMiddleware,
    REQUEST_ID_HEADER,
    get_request_id,
    request_id_var,
    setup_logging,
)


def build_app() -> FastAPI:
    app = FastAPI()
    app.add_middleware(RequestIdMiddleware)

    @app.get("/echo-rid")
    async def echo_rid():
        return {"request_id": get_request_id()}

    return app


# ── 中间件行为 ────────────────────────────────────────────────────────────────

class TestMiddleware:
    @pytest.mark.asyncio
    async def test_generates_request_id_when_absent(self):
        app = build_app()
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            resp = await client.get("/echo-rid")
        rid = resp.headers[REQUEST_ID_HEADER]
        assert len(rid) == 16
        assert rid == resp.json()["request_id"]

    @pytest.mark.asyncio
    async def test_echoes_inbound_request_id(self):
        app = build_app()
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            resp = await client.get("/echo-rid", headers={REQUEST_ID_HEADER: "trace-abc-123"})
        assert resp.headers[REQUEST_ID_HEADER] == "trace-abc-123"
        assert resp.json()["request_id"] == "trace-abc-123"

    @pytest.mark.asyncio
    async def test_sanitizes_control_chars_and_truncates(self):
        app = build_app()
        evil = "ok\nX-Injected:1" + "x" * 200
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            resp = await client.get("/echo-rid", headers={REQUEST_ID_HEADER: evil})
        rid = resp.headers[REQUEST_ID_HEADER]
        # 换行等控制字符被剥离（防日志/响应头注入），超长截断到 64
        assert "\n" not in rid
        assert len(rid) == 64
        assert rid == ("okX-Injected:1" + "x" * 200)[:64]

    @pytest.mark.asyncio
    async def test_contextvar_reset_after_request(self):
        assert get_request_id() == "-"
        app = build_app()
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            await client.get("/echo-rid", headers={REQUEST_ID_HEADER: "req-1"})
        # 请求结束后当前上下文不应残留
        assert get_request_id() == "-"


# ── 日志注入 ─────────────────────────────────────────────────────────────────

class TestLogCorrelation:
    def test_filter_injects_request_id(self):
        record = logging.LogRecord("t", logging.INFO, __file__, 1, "hello", None, None)
        token = request_id_var.set("rid-42")
        try:
            assert RequestIdFilter().filter(record)
            assert record.request_id == "rid-42"  # type: ignore[attr-defined]
        finally:
            request_id_var.reset(token)

    def test_filter_defaults_to_dash_outside_request(self):
        record = logging.LogRecord("t", logging.INFO, __file__, 1, "hi", None, None)
        RequestIdFilter().filter(record)
        assert record.request_id == "-"  # type: ignore[attr-defined]

    def test_setup_logging_text_format_includes_request_id(self, capsys):
        setup_logging(level="INFO", fmt="text")
        try:
            token = request_id_var.set("rid-text")
            try:
                logging.getLogger("unit.text").info("hello text")
            finally:
                request_id_var.reset(token)
            out = capsys.readouterr().out
            assert "[rid-text]" in out
            assert "hello text" in out
        finally:
            logging.getLogger().handlers.clear()

    def test_setup_logging_json_format_valid_json(self, capsys):
        setup_logging(level="INFO", fmt="json")
        try:
            token = request_id_var.set("rid-json")
            try:
                logging.getLogger("unit.json").warning("hello json")
            finally:
                request_id_var.reset(token)
            line = capsys.readouterr().out.strip().splitlines()[-1]
            payload = json.loads(line)
            assert payload["request_id"] == "rid-json"
            assert payload["level"] == "WARNING"
            assert payload["logger"] == "unit.json"
            assert payload["message"] == "hello json"
        finally:
            logging.getLogger().handlers.clear()


class TestJsonFormatter:
    def test_exception_included(self):
        formatter = JsonFormatter()
        try:
            raise ValueError("boom")
        except ValueError:
            import sys
            record = logging.LogRecord("t", logging.ERROR, __file__, 1, "failed", None, sys.exc_info())
        record.request_id = "rid-exc"  # type: ignore[attr-defined]
        payload = json.loads(formatter.format(record))
        assert payload["request_id"] == "rid-exc"
        assert "ValueError: boom" in payload["exc"]


# ── 主应用集成 ───────────────────────────────────────────────────────────────

def test_main_app_registers_request_id_middleware():
    from backend.main import app
    names = [m.cls for m in app.user_middleware]
    assert RequestIdMiddleware in names
