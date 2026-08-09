from __future__ import annotations

import json

from .evaluator import NL2SQLEvaluator


def main() -> int:
    report = NL2SQLEvaluator().run()
    print(json.dumps(report, ensure_ascii=False, indent=2))
    gates = (
        report["context_recall"] >= 0.90,
        report["table_accuracy"] >= 0.90,
        report["metric_accuracy"] >= 0.85,
        report["static_sql_validation"] >= 0.90,
    )
    return 0 if all(gates) else 1


if __name__ == "__main__":
    raise SystemExit(main())
