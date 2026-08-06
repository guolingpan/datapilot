"""Fast, local-first access to warehouse table metadata."""
from __future__ import annotations

import json
import re
import threading
from pathlib import Path
from typing import Optional


_DDL_PATH = Path(__file__).resolve().parent.parent / "data" / "all_ddls.json"
_REPORT_DIR = Path(__file__).resolve().parent.parent / "data" / "metric_lineage"
_lock = threading.Lock()
_cache: dict[str, str] = {}
_cache_mtime = -1.0

_COLUMN_RE = re.compile(r'^\s*`([^`]+)`\s+([a-zA-Z]+(?:\([^)]+\))?)', re.IGNORECASE)
_COMMENT_RE = re.compile(r'COMMENT\s+["\']([^"\']*)["\']', re.IGNORECASE)
_SKIP = {"primary", "key", "index", "unique", "partition", "duplicate", "distributed", "order", "properties"}


def get_all_ddls() -> dict[str, str]:
    """Return the in-process DDL map, reloading only when the file changes."""
    global _cache, _cache_mtime
    try:
        mtime = _DDL_PATH.stat().st_mtime
    except OSError:
        return {}
    if mtime != _cache_mtime:
        with _lock:
            if mtime != _cache_mtime:
                try:
                    _cache = json.loads(_DDL_PATH.read_text(encoding="utf-8"))
                    _cache_mtime = mtime
                except (OSError, json.JSONDecodeError):
                    _cache = {}
    return _cache


def get_ddl(table_name: str) -> Optional[str]:
    ddls = get_all_ddls()
    normalized = table_name.strip().strip("`").lower()
    exact = {key.lower(): value for key, value in ddls.items()}
    if normalized in exact:
        return exact[normalized]
    if "." not in normalized:
        matches = [value for key, value in ddls.items() if key.lower().split(".")[-1] == normalized]
        if len(matches) == 1:
            return matches[0]
    return None


def list_tables(layer: str = "") -> list[str]:
    names = sorted(get_all_ddls())
    if layer:
        prefix = layer.lower() + "."
        names = [name for name in names if name.lower().startswith(prefix)]
    return names


def parse_columns(ddl: str) -> list[dict[str, str]]:
    columns: list[dict[str, str]] = []
    for line in ddl.splitlines():
        match = _COLUMN_RE.match(line)
        if not match or match.group(1).lower() in _SKIP:
            continue
        comment = _COMMENT_RE.search(line)
        columns.append({
            "name": match.group(1),
            "type": match.group(2),
            "comment": comment.group(1) if comment else "",
        })
    return columns


def get_metric_report(table_name: str) -> Optional[str]:
    """Return the precomputed business/lineage report for a table, if present."""
    stem = table_name.strip().strip("`").split(".")[-1]
    if not re.fullmatch(r"[a-zA-Z0-9_]+", stem):
        return None
    candidates = [stem]
    base_stem = re.sub(r"_mid(?:_mod\d+)?$", "", stem)
    if base_stem != stem:
        candidates.append(base_stem)
    for candidate in candidates:
        path = _REPORT_DIR / f"{candidate}.md"
        try:
            if path.is_file():
                content = path.read_text(encoding="utf-8")
                if content.strip():
                    return content
        except OSError:
            continue
    return None
