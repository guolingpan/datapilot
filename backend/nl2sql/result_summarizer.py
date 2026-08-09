from __future__ import annotations

from decimal import Decimal
from typing import Any


class LocalResultSummarizer:
    """Deterministic summary that never transfers query values to an LLM."""

    def summarize(self, columns: list[str], rows: list[list[Any]], *, truncated: bool = False) -> str:
        if not rows:
            return "查询完成，但结果集为空。"
        numeric_columns = []
        for index, name in enumerate(columns):
            values = [row[index] for row in rows if index < len(row) and isinstance(row[index], (int, float, Decimal))]
            if values:
                numeric_columns.append(f"`{name}` 为数值字段")
        suffix = "；结果已截断" if truncated else ""
        numeric = "；" + "、".join(numeric_columns[:5]) if numeric_columns else ""
        return f"查询返回 **{len(rows)}** 行、**{len(columns)}** 列{numeric}{suffix}。数据值未发送给外部 LLM。"
