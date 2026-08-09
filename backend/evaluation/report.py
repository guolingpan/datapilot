from __future__ import annotations

import argparse
import asyncio
import json
from pathlib import Path

from .evaluator import NL2SQLEvaluator
from .executor import StarRocksEvaluationExecutor


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="DataPilot NL2SQL evaluation")
    parser.add_argument(
        "--mode", choices=("offline_context_eval", "online_generation_eval"),
        default="offline_context_eval",
    )
    parser.add_argument(
        "--dataset",
        type=Path,
        default=None,
        help="评测数据集 JSON 路径；不传时使用默认数据集",
    )
    parser.add_argument("--explain", action="store_true", help="在线模式连接 StarRocks 执行 EXPLAIN")
    parser.add_argument("--execute", action="store_true", help="在线模式以只读方式执行生成 SQL")
    return parser


async def _run(args: argparse.Namespace) -> dict:
    needs_database = args.explain or args.execute
    evaluator = NL2SQLEvaluator(
        **({"dataset": args.dataset} if args.dataset is not None else {}),
        executor=StarRocksEvaluationExecutor() if needs_database else None,
    )
    if args.mode == "offline_context_eval":
        if needs_database:
            raise ValueError("offline_context_eval 不允许启用 --explain/--execute")
        return evaluator.offline_context_eval()
    return await evaluator.online_generation_eval(
        enable_explain=args.explain,
        enable_execution=args.execute,
    )


def main() -> int:
    args = _parser().parse_args()
    report = asyncio.run(_run(args))
    print(json.dumps(report, ensure_ascii=False, indent=2))
    required = [
        report.get("context_recall"), report.get("table_accuracy"),
        report.get("metric_accuracy"), report.get("sql_valid_rate"),
    ]
    measured = [value for value in required if value is not None]
    return 0 if measured and all(value >= 0.85 for value in measured) else 1


if __name__ == "__main__":
    raise SystemExit(main())
