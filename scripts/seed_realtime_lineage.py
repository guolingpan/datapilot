"""
Seed script: parse StarRocks SQL ETL files → lineage nodes + edges in Neo4j.

每个 .sql 文件代表一个 ETL 任务：
  INSERT OVERWRITE/INTO target_table SELECT ... FROM source1 JOIN source2 ...

解析逻辑：
  - 目标表：从 INSERT OVERWRITE/INTO 提取 schema.table
  - 来源表：从 FROM / JOIN 提取有 schema 前缀的 schema.table（自动排除 CTE 别名）
  - 边：source → target，edge_type="sql_etl"，label=文件名

节点 ID 命名约定（跨脚本统一，防止不同系统同名表冲突）：
  StarRocks 实时  →  sr:{schema}.{table}      node_type=sr_table
  Hive 离线       →  hive:{schema}.{table}    node_type=hive_table  （seed_offline_lineage.py）
  Spark Job       →  spark:{job_name}          node_type=spark_job   （seed_offline_lineage.py）
  MySQL           →  mysql:{db_name}           node_type=mysql_db    （seed_flink_lineage.py）
  Kafka           →  kafka:{topic}             node_type=kafka_topic （seed_flink_lineage.py）
  Flink           →  flink:{task}              node_type=flink_job   （seed_flink_lineage.py）

同名表（如 ods.ods_bs_order）在 StarRocks 和 Hive 中是两个独立节点，
ID 不同、node_type 不同、meta_json.system 不同，图里颜色/图标各异，不会混淆。

Usage:
    python scripts/seed_realtime_lineage.py
    python scripts/seed_realtime_lineage.py --dry-run      # 只打印，不写 Neo4j
    python scripts/seed_realtime_lineage.py --dir /path    # 自定义目录
"""
from __future__ import annotations

import asyncio
import json
import os
import re
import sys
import argparse
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backend.db.lineage_store import LineageStore

# ── 配置 ────────────────────────────────────────────────────────────────────────

DEFAULT_SQL_DIR = "/Users/mac/Desktop/bigdata/realtimedatawarehouse/starrocks"

# 只接受这些 schema 作为有效表引用，过滤掉系统关键字误匹配
VALID_SCHEMAS = {"ods", "src", "dwd", "dwm", "dws", "dim", "ads", "cms"}

# 跳过这些子目录
SKIP_DIRS = {"test"}

# 跳过含这些关键词的文件名（历史版本、备份）
SKIP_FILENAME_KEYWORDS = {"_bak", "_backup", "_old", "_v1.", "_v2.", "_v3.", "_v4."}

# ── SQL 解析 ─────────────────────────────────────────────────────────────────────

# 去掉块注释  /* ... */
_BLOCK_COMMENT = re.compile(r'/\*.*?\*/', re.DOTALL)
# 去掉行注释  -- ...
_LINE_COMMENT = re.compile(r'--[^\n]*')
# 替换模板变量  ${date_var}
_TEMPLATE_VAR = re.compile(r'\$\{[^}]+\}')

# INSERT 目标表：insert overwrite/into `schema`.`table` 或 schema.table
_INSERT_TARGET = re.compile(
    r'\binsert\s+(?:overwrite|into)\s+`?(\w+)`?\s*\.\s*`?(\w+)`?',
    re.IGNORECASE,
)

# FROM/JOIN 来源表：必须有 schema 前缀，自动排除无前缀的 CTE 别名
_SOURCE_TABLE = re.compile(
    r'\b(?:from|join)\s+`?(\w+)`?\s*\.\s*`?(\w+)`?',
    re.IGNORECASE,
)


def clean_sql(raw: str) -> str:
    sql = _BLOCK_COMMENT.sub(' ', raw)
    sql = _LINE_COMMENT.sub(' ', sql)
    sql = _TEMPLATE_VAR.sub("'2024-01-01'", sql)
    return sql


def extract_lineage(sql_text: str) -> tuple[set[str], set[str]]:
    """Return (targets, sources) as sets of 'schema.table' strings."""
    sql = clean_sql(sql_text)

    targets: set[str] = set()
    for m in _INSERT_TARGET.finditer(sql):
        schema, table = m.group(1).lower(), m.group(2).lower()
        if schema in VALID_SCHEMAS:
            targets.add(f"{schema}.{table}")

    sources: set[str] = set()
    for m in _SOURCE_TABLE.finditer(sql):
        schema, table = m.group(1).lower(), m.group(2).lower()
        if schema in VALID_SCHEMAS:
            name = f"{schema}.{table}"
            if name not in targets:   # 排除自引用（增量写入自身的情况）
                sources.add(name)

    return targets, sources


# ── 文件扫描 ──────────────────────────────────────────────────────────────────────

def should_skip(path: Path) -> bool:
    if any(part in SKIP_DIRS for part in path.parts):
        return True
    fname = path.name.lower()
    return any(kw in fname for kw in SKIP_FILENAME_KEYWORDS)


def scan_sql_dir(base_dir: str) -> list[tuple[Path, str, str]]:
    """Return list of (path, layer, table_name) for all valid SQL files."""
    base = Path(base_dir)
    results = []
    for sql_file in sorted(base.rglob("*.sql")):
        if should_skip(sql_file):
            continue
        # layer = immediate subdirectory name under base
        try:
            layer = sql_file.relative_to(base).parts[0]
        except (ValueError, IndexError):
            layer = "unknown"
        table_name = sql_file.stem
        results.append((sql_file, layer, table_name))
    return results


# ── 主逻辑 ────────────────────────────────────────────────────────────────────────

def build_graph(sql_dir: str) -> tuple[list[dict], list[dict], dict]:
    """Parse all SQL files and build node/edge lists. Returns (nodes, edges, stats)."""
    files = scan_sql_dir(sql_dir)

    all_tables: dict[str, dict] = {}   # table_name → node dict
    all_edges: dict[str, dict] = {}    # "src→tgt" → edge dict
    stats = defaultdict(int)

    def ensure_node(full_name: str, description: str | None = None) -> None:
        if full_name in all_tables:
            return
        parts = full_name.split(".", 1)
        schema = parts[0] if len(parts) == 2 else "unknown"
        all_tables[full_name] = {
            "id": f"sr:{full_name}",
            "node_type": "sr_table",
            "name": full_name,
            "layer": schema,
            "description": description or f"StarRocks {schema} 层表",
            "meta_json": json.dumps({"system": "starrocks", "pipeline": "realtime"}),
        }

    stats["total_files"] = len(files)

    for sql_file, layer, table_name in files:
        try:
            raw = sql_file.read_text(encoding="utf-8", errors="replace")
        except Exception as e:
            print(f"  [WARN] 读取失败 {sql_file.name}: {e}")
            stats["read_errors"] += 1
            continue

        targets, sources = extract_lineage(raw)

        if not targets:
            # 兜底：从文件名推断目标表
            inferred = f"{layer}.{table_name}"
            if layer in VALID_SCHEMAS:
                targets.add(inferred)
                stats["inferred_targets"] += 1

        stats["parsed_files"] += 1
        stats["targets_total"] += len(targets)
        stats["sources_total"] += len(sources)

        for tgt in targets:
            ensure_node(tgt, f"StarRocks {tgt.split('.')[0]} 层 · {sql_file.name}")

        for src in sources:
            ensure_node(src)

        for tgt in targets:
            for src in sources:
                key = f"sr:{src}→sr:{tgt}"
                if key not in all_edges:
                    all_edges[key] = {
                        "source_id": f"sr:{src}",
                        "target_id": f"sr:{tgt}",
                        "edge_type": "sql_etl",
                        "label": sql_file.name,
                    }
                    stats["edges_new"] += 1

    nodes = list(all_tables.values())
    edges = list(all_edges.values())
    return nodes, edges, dict(stats)


async def seed(store: LineageStore, sql_dir: str, dry_run: bool) -> None:
    print(f"\n扫描目录: {sql_dir}")
    nodes, edges, stats = build_graph(sql_dir)

    print(f"\n解析结果:")
    print(f"  SQL 文件:   {stats.get('parsed_files', 0)} / {stats.get('total_files', 0)}")
    print(f"  节点:       {len(nodes)}")
    print(f"  边:         {len(edges)}")
    if stats.get("inferred_targets"):
        print(f"  兜底推断:   {stats['inferred_targets']} 个目标表（从文件名）")
    if stats.get("read_errors"):
        print(f"  读取错误:   {stats['read_errors']} 个文件")

    # Layer breakdown
    layer_counts: dict[str, int] = defaultdict(int)
    for n in nodes:
        layer_counts[n["layer"]] += 1
    print(f"\n各层节点数:")
    for layer in sorted(layer_counts):
        print(f"  {layer:8s}: {layer_counts[layer]}")

    if dry_run:
        print("\n[dry-run] 跳过写入 Neo4j")
        # Print sample edges
        print("\n示例边（前10条）:")
        for e in list(edges)[:10]:
            print(f"  {e['source_id']} → {e['target_id']}  [{e['label']}]")
        return

    print("\n写入 Neo4j...")
    await store.init()
    n_count = await store.bulk_upsert_nodes(nodes)
    e_count = await store.bulk_upsert_edges(edges)
    print(f"完成: {n_count} 节点, {e_count} 边 已写入")
    await store.close()


async def main() -> None:
    parser = argparse.ArgumentParser(description="Seed realtime StarRocks lineage into Neo4j")
    parser.add_argument("--dir", default=DEFAULT_SQL_DIR, help="StarRocks SQL 目录")
    parser.add_argument("--dry-run", action="store_true", help="只解析打印，不写 Neo4j")
    args = parser.parse_args()

    store = LineageStore()
    await seed(store, args.dir, dry_run=args.dry_run)


if __name__ == "__main__":
    asyncio.run(main())
