"""Extract safe document metadata without copying document bodies."""
from __future__ import annotations

import re


_TABLE = re.compile(r"(?<![\w])(?:`)?((?:ads|dws|dwm|dwd|dim|ods)\.[a-zA-Z0-9_]+)(?:`)?", re.I)


def parse_document_metadata(text: str) -> dict:
    headings = [
        re.sub(r"\s+", " ", value).strip()
        for value in re.findall(r"(?m)^#{1,3}\s+(.+?)\s*$", text)
    ]
    tables = sorted({value.lower() for value in _TABLE.findall(text)})
    metric_signals = sorted({
        signal for signal in ("指标", "口径", "公式", "粒度", "维度", "留存", "收入", "用户", "ROI")
        if signal.lower() in text.lower()
    })
    return {"headings": headings[:30], "referenced_tables": tables, "metric_signals": metric_signals}
