"""Offline regression gate for the deterministic DWM expert contract."""
from __future__ import annotations

import asyncio
import json
import sys
from pathlib import Path

PROJECT_ROOT = Path(__file__).parents[2]
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

from backend.agent.skills.dwm_expert_skill import (
    _extract_dwm_tables,
    _render_catalog,
    _render_sql_example,
    _render_table_evidence,
    classify_dwm_question,
)
from backend.services.dwm_expert_service import DwmExpertService


CASES = Path(__file__).parents[1] / "data" / "evaluations" / "dwm_expert_cases.json"


async def evaluate() -> list[str]:
    cases = json.loads(CASES.read_text(encoding="utf-8"))
    service = DwmExpertService()
    failures: list[str] = []
    for case in cases:
        tables = _extract_dwm_tables(case["question"])
        actual_type = classify_dwm_question(case["question"], bool(tables))
        if actual_type != case["expected_type"]:
            failures.append(f"{case['id']}: type={actual_type}, expected={case['expected_type']}")
            continue
        if case.get("expected_table") and tables != [case["expected_table"]]:
            failures.append(f"{case['id']}: tables={tables}")
            continue
        if tables:
            evidence = await service.collect(tables[0])
            answer = _render_table_evidence(evidence)
        else:
            catalog = await service.catalog()
            answer = _render_catalog(catalog)
            if actual_type == "sql_example" and catalog:
                answer += _render_sql_example(await service.collect(catalog[0].table))
        for phrase in case["required_phrases"]:
            if phrase not in answer:
                failures.append(f"{case['id']}: missing phrase {phrase!r}")
    return failures


if __name__ == "__main__":
    problems = asyncio.run(evaluate())
    if problems:
        print("DWM expert evaluation failed:")
        print("\n".join(f"- {item}" for item in problems))
        raise SystemExit(1)
    print("DWM expert evaluation passed")
