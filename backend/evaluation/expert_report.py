from __future__ import annotations

import asyncio
import json

from .expert_evaluator import ExpertEvaluator
from .expert_replay import ReplayExpertRunner


def main() -> int:
    report = asyncio.run(ExpertEvaluator(ReplayExpertRunner()).evaluate())
    print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0 if report["failure_count"] == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
