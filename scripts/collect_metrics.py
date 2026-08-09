#!/usr/bin/env python
"""
项目量化指标采集脚本 — datapilot

为简历/面试/汇报生成可复核的量化数据。分两类：
  • 静态指标：不依赖外部服务，永远可采集（测试数、代码行、技能数、API 路由、配置项等）
  • 运行时指标：需连通对应服务（ChromaDB / Neo4j / Qdrant），不可达时优雅跳过并标注

用法：
    cd /Users/mac/Desktop/code/datapilot
    .venv/bin/python scripts/collect_metrics.py            # 打印报告
    .venv/bin/python scripts/collect_metrics.py --json     # 输出 JSON
    .venv/bin/python scripts/collect_metrics.py --md       # 追加写入 docs/METRICS.md
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
from datetime import datetime
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent
BACKEND = PROJECT_ROOT / "backend"
FRONTEND = PROJECT_ROOT / "frontend"
sys.path.insert(0, str(PROJECT_ROOT))

SKIP_DIRS = {".venv", "node_modules", "dist", "__pycache__", ".git", "build", ".pytest_cache"}


# ── 静态指标 ──────────────────────────────────────────────────────────────

def count_lines(paths: list[Path], exts: set[str]) -> tuple[int, int, int]:
    """返回 (文件数, 总行数, 非空行数)"""
    files = total = nonblank = 0
    for root in paths:
        if not root.exists():
            continue
        for p in root.rglob("*"):
            if p.suffix not in exts or not p.is_file():
                continue
            if any(part in SKIP_DIRS for part in p.parts):
                continue
            files += 1
            try:
                text = p.read_text(encoding="utf-8", errors="replace")
            except Exception:
                continue
            lines = text.splitlines()
            total += len(lines)
            nonblank += sum(1 for ln in lines if ln.strip())
    return files, total, nonblank


def count_pytest_tests() -> int | str:
    """用 pytest --collect-only 精确统计测试数。"""
    try:
        out = subprocess.run(
            [sys.executable, "-m", "pytest", "backend/tests/", "--collect-only", "-q"],
            cwd=PROJECT_ROOT, capture_output=True, text=True, timeout=120,
        )
        for line in reversed(out.stdout.splitlines()):
            if " tests collected" in line or " test collected" in line:
                num = line.split()[0]
                return int(num.replace(",", ""))
        return out.stdout.strip().splitlines()[-1] if out.stdout else "unknown"
    except Exception as exc:
        return f"error: {exc}"


def count_skills() -> int:
    return len([
        p for p in (BACKEND / "agent" / "skills").glob("*.py")
        if p.name != "__init__.py"
    ])


def count_api_routes() -> int:
    try:
        import backend.main as m
        return len([r for r in m.app.routes if hasattr(r, "methods")])
    except Exception as exc:
        return f"error: {exc}"


def count_settings() -> int:
    try:
        from backend.config import Settings
        return len(Settings.model_fields)
    except Exception as exc:
        return f"error: {exc}"


def count_sqlglot_dialects() -> int:
    try:
        import sqlglot
        return len(sqlglot.dialects.dialect.Dialect.classes)
    except Exception as exc:
        return f"error: {exc}"


def count_warehouse_sql_files() -> int:
    bigdata = Path("/Users/mac/Desktop/bigdata")
    if not bigdata.exists():
        return 0
    return sum(1 for _ in bigdata.rglob("*.sql"))


# ── 运行时指标（可选，优雅降级）──────────────────────────────────────────

def count_chroma() -> dict | str:
    try:
        import chromadb
        from backend.config import get_settings
        client = chromadb.PersistentClient(path=get_settings().chroma_db_path)
        return {c.name: c.count() for c in client.list_collections()}
    except Exception as exc:
        return f"skipped: {type(exc).__name__}"


def count_neo4j() -> dict | str:
    try:
        from neo4j import GraphDatabase
        from backend.config import get_settings
        s = get_settings()
        driver = GraphDatabase.driver(s.neo4j_uri, auth=(s.neo4j_user, s.neo4j_password))
        with driver.session() as sess:
            nodes = sess.run("MATCH (n:LineageNode) RETURN count(n) AS c").single()["c"]
            edges = sess.run("MATCH ()-[r:FLOWS_TO]->() RETURN count(r) AS c").single()["c"]
        driver.close()
        return {"nodes": nodes, "edges": edges}
    except Exception as exc:
        return f"skipped: {type(exc).__name__}"


def count_qdrant() -> dict | str:
    try:
        from qdrant_client import QdrantClient
        client = QdrantClient(path=str(BACKEND / "data" / "qdrant"))
        cols = client.get_collections().collections
        return {c.name: client.count(c.name).count for c in cols}
    except Exception as exc:
        return f"skipped: {type(exc).__name__}"


# ── 汇总 ──────────────────────────────────────────────────────────────────

def collect() -> dict:
    be_files, be_total, be_nonblank = count_lines([BACKEND], {".py"})
    fe_files, fe_total, fe_nonblank = count_lines(
        [FRONTEND / "src"], {".ts", ".vue", ".tsx", ".js"}
    )
    return {
        "generated_at": datetime.now().isoformat(timespec="seconds"),
        "static": {
            "tests": count_pytest_tests(),
            "skills": count_skills(),
            "api_routes": count_api_routes(),
            "settings_fields": count_settings(),
            "sqlglot_dialects": count_sqlglot_dialects(),
            "warehouse_sql_files": count_warehouse_sql_files(),
            "backend_py": {"files": be_files, "lines": be_total, "nonblank": be_nonblank},
            "frontend_src": {"files": fe_files, "lines": fe_total, "nonblank": fe_nonblank},
        },
        "runtime": {
            "chromadb_collections": count_chroma(),
            "neo4j_lineage": count_neo4j(),
            "qdrant_memory": count_qdrant(),
        },
    }


def render_report(data: dict) -> str:
    s, r = data["static"], data["runtime"]
    be, fe = s["backend_py"], s["frontend_src"]
    lines = [
        "# datapilot 量化指标",
        f"_生成时间：{data['generated_at']}（scripts/collect_metrics.py）_",
        "",
        "## 规模",
        f"- 自动化测试用例：**{s['tests']}** 个（pytest 采集）",
        f"- 智能技能（意图）：**{s['skills']}** 个",
        f"- 后端 API 路由：**{s['api_routes']}** 条",
        f"- 可配置项（Settings）：**{s['settings_fields']}** 项",
        f"- 支持 SQL 方言（sqlglot）：**{s['sqlglot_dialects']}** 种",
        f"- 数仓 SQL 文件（血缘解析输入）：**{s['warehouse_sql_files']}** 个",
        "",
        "## 代码量",
        f"- 后端 Python：{be['files']} 个文件 / {be['lines']:,} 行（非空 {be['nonblank']:,}）",
        f"- 前端 TS/Vue：{fe['files']} 个文件 / {fe['lines']:,} 行（非空 {fe['nonblank']:,}）",
        "",
        "## 运行时数据（不可达时自动跳过）",
        f"- ChromaDB 知识库向量：{r['chromadb_collections']}",
        f"- Neo4j 血缘图：{r['neo4j_lineage']}",
        f"- Qdrant 用户记忆：{r['qdrant_memory']}",
        "",
    ]
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description="采集 datapilot 量化指标")
    parser.add_argument("--json", action="store_true", help="输出 JSON")
    parser.add_argument("--md", action="store_true", help="写入 docs/METRICS.md")
    args = parser.parse_args()

    data = collect()
    if args.json:
        print(json.dumps(data, ensure_ascii=False, indent=2))
        return

    report = render_report(data)
    print(report)
    if args.md:
        out = PROJECT_ROOT / "docs" / "METRICS.md"
        out.parent.mkdir(exist_ok=True)
        out.write_text(report, encoding="utf-8")
        print(f"[已写入 {out}]")


if __name__ == "__main__":
    main()
