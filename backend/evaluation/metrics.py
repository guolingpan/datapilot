from __future__ import annotations


def ratio(passed: int, total: int) -> float:
    return round(passed / total, 4) if total else 0.0
