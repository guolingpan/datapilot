from __future__ import annotations


class ResultGuard:
    """Hard policy boundary: query rows must never be sent to an external LLM."""

    allow_external_llm = False

    def assert_external_transfer_allowed(self, rows: object) -> None:
        if rows:
            raise PermissionError("查询明细及聚合结果禁止发送给外部 LLM")
