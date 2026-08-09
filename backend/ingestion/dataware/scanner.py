"""Allowlisted source discovery without following nested repositories or build output."""
from __future__ import annotations

import hashlib
from pathlib import Path

from .schemas import SourceRef


ALLOWED_SUFFIXES = {".sql", ".md", ".java"}
EXCLUDED_PARTS = {".git", ".idea", ".vscode", "target", "classes", "node_modules", "__pycache__"}
REPOSITORIES = {"batchdatawarehouse", "realtimedatawarehouse", "flinkproject"}


def scan_sources(root: Path) -> list[tuple[Path, SourceRef]]:
    root = root.resolve()
    discovered: list[tuple[Path, SourceRef]] = []
    if not root.is_dir():
        return discovered
    for path in sorted(root.rglob("*")):
        if not path.is_file() or path.suffix.lower() not in ALLOWED_SUFFIXES:
            continue
        relative = path.relative_to(root)
        if any(part in EXCLUDED_PARTS for part in relative.parts):
            continue
        repository = relative.parts[0] if relative.parts and relative.parts[0] in REPOSITORIES else "unknown"
        raw = path.read_bytes()
        source_type = {".sql": "sql", ".md": "documentation", ".java": "java"}[path.suffix.lower()]
        discovered.append((path, SourceRef(
            path=relative.as_posix(),
            source_type=source_type,
            sha256=hashlib.sha256(raw).hexdigest(),
            repository=repository,
        )))
    return discovered
