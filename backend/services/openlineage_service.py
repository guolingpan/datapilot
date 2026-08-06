"""
OpenLineage / Marquez 上报服务 — Phase 4 生产增强

功能：
  1. 将 SQL 执行成功事件上报到 Marquez（OpenLineage 协议）
  2. 完全可选：通过 OPENLINEAGE_ENABLED=true 启用
  3. 上报失败不影响主流程（静默降级）

Marquez 兼容的 RunEvent 格式：
  POST http://<marquez-host>:5000/api/v1/lineage
  Content-Type: application/json
  Body: { "eventType": "COMPLETE", "eventTime": "...", "run": {...}, ... }

依赖：
  httpx（异步 HTTP 客户端，已包含在 vanna[chromadb,openai] 依赖树中）
  若未安装，pip install httpx
"""
from __future__ import annotations

import asyncio
import logging
from datetime import datetime, timezone
from typing import List, Optional
from uuid import uuid4

from backend.config import get_settings

logger = logging.getLogger(__name__)


# ── OpenLineage 协议 Pydantic-free 结构体（轻量 dict 序列化）──────────────────

def _now_iso() -> str:
    """UTC ISO-8601 时间戳，OpenLineage 协议要求。"""
    return datetime.now(tz=timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3] + "Z"


def _build_run_event(
    *,
    job_name: str,
    namespace: str,
    sql: str,
    input_tables: List[str],
    output_tables: List[str],
    run_id: Optional[str] = None,
) -> dict:
    """
    构建一个 OpenLineage COMPLETE RunEvent。

    job_name    — SQL job 名称（通常为目标表名或查询摘要）
    namespace   — 逻辑命名空间（如 nl2sql / starrocks）
    sql         — 执行的 SQL 语句
    input_tables  — 上游表名列表
    output_tables — 下游/目标表名列表（SELECT 查询为空）
    """
    rid = run_id or str(uuid4())
    event_time = _now_iso()

    def _make_dataset(table_name: str) -> dict:
        parts = table_name.split(".")
        ds_name = parts[-1] if parts else table_name
        ds_ns = f"{namespace}/{parts[0]}" if len(parts) > 1 else namespace
        return {
            "namespace": ds_ns,
            "name": ds_name,
            "facets": {},
        }

    return {
        "eventType": "COMPLETE",
        "eventTime": event_time,
        "run": {
            "runId": rid,
            "facets": {
                "nominalTime": {
                    "_producer": "nl2sql-agent",
                    "_schemaURL": (
                        "https://openlineage.io/spec/facets/1-0-1/"
                        "NominalTimeRunFacet.json"
                    ),
                    "nominalStartTime": event_time,
                },
            },
        },
        "job": {
            "namespace": namespace,
            "name": job_name,
            "facets": {
                "sql": {
                    "_producer": "nl2sql-agent",
                    "_schemaURL": (
                        "https://openlineage.io/spec/facets/1-0-1/SQLJobFacet.json"
                    ),
                    "query": sql[:4000],
                },
            },
        },
        "inputs":  [_make_dataset(t) for t in input_tables],
        "outputs": [_make_dataset(t) for t in output_tables],
        "producer": "nl2sql-agent",
        "schemaURL": "https://openlineage.io/spec/1-0-5/OpenLineage.json",
    }


# ── Service class ─────────────────────────────────────────────────────────────

class OpenLineageService:
    """
    轻量级 OpenLineage 上报服务。

    - emit_sql_event 在后台 task 中调用，不阻塞主流程
    - 上报失败只记录 WARNING 日志，不抛异常
    """

    def __init__(self) -> None:
        self._settings = get_settings()
        self._http_client: Optional[httpx.AsyncClient] = None

    @property
    def enabled(self) -> bool:
        return self._settings.openlineage_enabled

    def _get_http_client(self) -> httpx.AsyncClient:
        """Return a lazily-created, reusable AsyncClient."""
        if self._http_client is None:
            import httpx
            self._http_client = httpx.AsyncClient(timeout=self._settings.openlineage_timeout)
        return self._http_client

    async def emit_sql_event(
        self,
        *,
        sql: str,
        question: str,
        input_tables: Optional[List[str]] = None,
        output_tables: Optional[List[str]] = None,
    ) -> None:
        """
        上报一次 SQL 执行完成事件到 Marquez。
        应在后台 task 中调用：asyncio.create_task(svc.emit_sql_event(...))
        """
        if not self.enabled:
            return

        # Derive a short job name from the question
        job_name = (question[:60] + "...") if len(question) > 60 else question
        job_name = job_name.replace(" ", "_").replace("/", "-")[:80]

        # Extract table names from SQL if not provided
        if input_tables is None or output_tables is None:
            from backend.services.sql_safety import extract_table_names
            tables = list(extract_table_names(sql, dialect="mysql"))
            input_tables = input_tables or tables
            output_tables = output_tables or []

        event = _build_run_event(
            job_name=job_name,
            namespace=self._settings.openlineage_namespace,
            sql=sql,
            input_tables=input_tables,
            output_tables=output_tables,
        )

        await self._post_event(event)

    async def _post_event(self, event: dict) -> None:
        """HTTP POST to Marquez API. Silently swallows all errors."""
        url = f"{self._settings.openlineage_url.rstrip('/')}/api/v1/lineage"
        try:
            client = self._get_http_client()
            resp = await client.post(url, json=event)
            if resp.status_code >= 400:
                logger.warning(
                    "OpenLineage: Marquez returned %s for job '%s'",
                    resp.status_code,
                    event.get("job", {}).get("name", "?"),
                )
            else:
                logger.debug(
                    "OpenLineage: emitted COMPLETE event for job '%s'",
                    event.get("job", {}).get("name", "?"),
                )
        except Exception as exc:
            logger.warning("OpenLineage: emit failed (non-critical): %s", exc)


# ── Singleton ─────────────────────────────────────────────────────────────────

_openlineage_instance: Optional[OpenLineageService] = None


def get_openlineage_service() -> OpenLineageService:
    """全局单例，避免重复创建。"""
    global _openlineage_instance
    if _openlineage_instance is None:
        _openlineage_instance = OpenLineageService()
    return _openlineage_instance
