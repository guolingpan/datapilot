"""Execution boundary intentionally disabled until the governed Doris adapter is approved."""
from __future__ import annotations


class ExecutionDisabledError(RuntimeError):
    pass


class OfflineExecutor:
    async def execute(self, sql: str):
        raise ExecutionDisabledError("当前阶段未连接 Doris；SQL 仅完成 L0-L2 离线验证")
