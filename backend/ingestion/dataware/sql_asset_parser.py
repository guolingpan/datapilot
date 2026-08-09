"""Low-risk SQL asset extraction. SQL bodies never enter the generated snapshot."""
from __future__ import annotations

import re


_TARGET_PATTERNS = (
    re.compile(r"(?is)\binsert\s+(?:overwrite\s+table|overwrite|into)\s+`?([\w]+)`?\s*\.\s*`?([\w]+)`?"),
    re.compile(r"(?is)\bcreate\s+(?:or\s+replace\s+)?(?:table|view)\s+(?:if\s+not\s+exists\s+)?`?([\w]+)`?\s*\.\s*`?([\w]+)`?"),
)
_SOURCE_PATTERN = re.compile(r"(?is)\b(?:from|join)\s+`?([a-zA-Z_]\w*)`?\s*\.\s*`?([a-zA-Z_]\w*)`?")


def normalize_table(schema: str, table: str) -> str:
    return f"{schema.lower()}.{table.lower()}"


def parse_sql_asset(text: str) -> dict:
    targets: list[str] = []
    for pattern in _TARGET_PATTERNS:
        targets.extend(normalize_table(*match) for match in pattern.findall(text))
    sources = [normalize_table(*match) for match in _SOURCE_PATTERN.findall(text)]
    return {
        "targets": sorted(set(targets)),
        "sources": sorted(set(sources) - set(targets)),
        "statement_kinds": sorted(set(match.lower() for match in re.findall(
            r"(?i)\b(insert|create|select|with)\b", text
        ))),
    }
