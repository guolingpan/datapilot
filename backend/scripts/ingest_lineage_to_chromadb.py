"""
将 parse_etl_lineage.py 生成的血缘结果批量写入 ChromaDB。

写入三类内容：
  1. documentation — 每个指标的血缘报告（用于"这个指标怎么算"类问题）
  2. sql           — 每个 CTE 片段 + 对应的自然语言问题（用于 NL2SQL 复用）
  3. documentation — 指标目录汇总（用于"有哪些指标"类问题）

用法：
  python ingest_lineage_to_chromadb.py             # 全量入库
  python ingest_lineage_to_chromadb.py --dry-run   # 只打印不写入
  python ingest_lineage_to_chromadb.py --layer ads # 只入某一层
"""

from __future__ import annotations
import json
import argparse
import sys
import os
import logging
from pathlib import Path

# ── 路径设置 ──────────────────────────────────────────────────────────────────
ROOT = Path(__file__).parent.parent.parent   # db_nl2sql/
sys.path.insert(0, str(ROOT))
os.chdir(ROOT)

from backend.config import get_settings
from backend.services.vanna_service import LLMVanna

logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
logger = logging.getLogger(__name__)

LINEAGE_DIR = ROOT / "backend/data/metric_lineage"

# ─────────────────────────────────────────────────────────────────────────────
# 构建写入内容
# ─────────────────────────────────────────────────────────────────────────────

def build_metric_doc(meta: dict, md_text: str) -> str:
    """
    生成写入 ChromaDB documentation 的文本。
    格式：结构化描述 + 完整血缘报告，便于向量检索。
    """
    target = meta.get("target_table", "")
    layer = meta.get("layer", "")
    sources = meta.get("all_source_tables", [])

    # 提取所有指标名（聚合字段）
    metrics = [
        m["name"] for m in meta.get("final_select", {}).get("output_metrics", [])
        if m.get("is_aggregate")
    ]

    header = f"""【指标血缘文档】
目标表：{target}
数据层：{layer}
来源表：{', '.join(sources)}
输出指标：{', '.join(metrics) if metrics else '见报告'}

"""
    return header + md_text


def build_cte_sql_pairs(meta: dict) -> list[tuple[str, str]]:
    """
    从 CTE 信息生成 (question, sql) 训练对。
    每个 CTE → 一个可复用的 SQL 片段 + 自然语言描述。
    """
    pairs = []
    target = meta.get("target_table", "")

    for cte in meta.get("ctes", []):
        cte_name = cte["cte_name"]
        raw_sql = cte.get("raw_sql", "").strip()
        if not raw_sql or len(raw_sql) < 20:
            continue

        sources = [s["table"] for s in cte["sources"] if not s["table"].startswith("(")]
        filters = [
            s["filter_condition"] for s in cte["sources"]
            if s.get("filter_condition")
        ]

        # 生成自然语言问题
        question = _infer_cte_question(cte_name, sources, filters, target)
        if question:
            # CTE 包装为可运行的 SELECT
            sql = f"-- CTE: {cte_name}（来自 {target}）\nWITH {cte_name} AS (\n{raw_sql}\n)\nSELECT * FROM {cte_name} LIMIT 100"
            pairs.append((question, sql))

    return pairs


def _infer_cte_question(cte_name: str, sources: list, filters: list, target: str) -> str:
    """根据 CTE 名称和来源推断自然语言问题"""
    name = cte_name.lower()
    src_str = "、".join(s.split(".")[-1] for s in sources[:2]) if sources else "相关表"

    # 按命名模式匹配
    if any(k in name for k in ["dau", "active", "活跃"]):
        return f"查询日活用户数（DAU），来源：{src_str}"
    if any(k in name for k in ["pay", "order", "income", "订单", "付费"]):
        return f"查询付费用户和订单数据，来源：{src_str}"
    if any(k in name for k in ["sub", "subscri", "订阅"]):
        return f"查询订阅用户数据，来源：{src_str}"
    if any(k in name for k in ["user", "reg", "注册"]):
        return f"查询用户注册信息，来源：{src_str}"
    if any(k in name for k in ["ad", "广告", "cost", "spend"]):
        return f"查询广告相关数据，来源：{src_str}"
    if any(k in name for k in ["retention", "留存"]):
        return f"查询用户留存数据，来源：{src_str}"
    if any(k in name for k in ["watch", "play", "观看", "播放"]):
        return f"查询内容播放数据，来源：{src_str}"

    # 兜底：用 CTE 名称本身
    return f"获取 {cte_name} 数据（{target} 的中间层），来源：{src_str}"


def build_metric_catalog(all_meta: list[dict]) -> str:
    """生成全量指标目录文档，写入一次供"有哪些指标"检索"""
    lines = ["# 全量指标目录\n"]

    by_layer: dict[str, list] = {}
    for m in all_meta:
        layer = m.get("layer", "other")
        by_layer.setdefault(layer, []).append(m)

    for layer, items in sorted(by_layer.items()):
        valid_items = [m for m in items if m.get("target_table")]
        lines.append(f"\n## {layer.upper()} 层（{len(valid_items)} 个表）\n")
        for m in sorted(valid_items, key=lambda x: x.get("target_table", "")):
            target = m.get("target_table", "")
            sources = m.get("all_source_tables", [])
            metrics = [
                mt["name"] for mt in m.get("final_select", {}).get("output_metrics", [])
                if mt.get("is_aggregate")
            ]
            lines.append(f"- **{target}**")
            if metrics:
                lines.append(f"  指标：{', '.join(metrics[:6])}" +
                              (f"...等{len(metrics)}个" if len(metrics) > 6 else ""))
            if sources:
                real_sources = [s for s in sources if "." in s]
                if real_sources:
                    lines.append(f"  来源：{', '.join(real_sources[:4])}")

    return "\n".join(lines)


# ─────────────────────────────────────────────────────────────────────────────
# 入库主逻辑
# ─────────────────────────────────────────────────────────────────────────────

def load_lineage_files(layer: str | None = None) -> list[tuple[dict, str]]:
    """加载 JSON + MD 文件对"""
    results = []
    for json_path in sorted(LINEAGE_DIR.glob("*.json")):
        if json_path.name.startswith("_"):
            continue
        md_path = json_path.with_suffix(".md")
        if not md_path.exists():
            continue
        try:
            meta = json.loads(json_path.read_text())
            md_text = md_path.read_text()
            if layer and meta.get("layer") != layer:
                continue
            results.append((meta, md_text))
        except Exception as e:
            logger.warning("Skip %s: %s", json_path.name, e)
    return results


def ingest(dry_run: bool = False, layer: str | None = None):
    items = load_lineage_files(layer)
    logger.info("Loaded %d lineage files", len(items))

    if not dry_run:
        vanna = LLMVanna()

    doc_count = 0
    sql_count = 0
    all_meta = [meta for meta, _ in items]

    for meta, md_text in items:
        target = meta.get("target_table", "")
        if not target:
            continue   # 跳过无法解析出目标表的文件（bak/view）

        # 1. 血缘文档
        doc = build_metric_doc(meta, md_text)
        if dry_run:
            logger.info("[DRY] documentation: %s (%d chars)", target, len(doc))
        else:
            try:
                vanna.train(documentation=doc)
                doc_count += 1
                logger.info("✓ doc  %s", target)
            except Exception as e:
                logger.warning("✗ doc  %s: %s", target, e)

        # 2. CTE SQL 训练对
        pairs = build_cte_sql_pairs(meta)
        for question, sql in pairs:
            if dry_run:
                logger.info("[DRY] sql pair: Q=%s", question[:60])
            else:
                try:
                    vanna.train(question=question, sql=sql)
                    sql_count += 1
                except Exception as e:
                    logger.warning("✗ sql  %s: %s", question[:40], e)

    # 3. 指标目录（写一次）
    catalog = build_metric_catalog(all_meta)
    if dry_run:
        logger.info("[DRY] catalog doc: %d chars", len(catalog))
        logger.info("\n--- catalog preview (first 500 chars) ---\n%s", catalog[:500])
    else:
        try:
            vanna.train(documentation=catalog)
            logger.info("✓ metric catalog written")
        except Exception as e:
            logger.warning("✗ catalog: %s", e)

    logger.info("\n=== 入库完成 ===")
    logger.info("documentation: %d 条", doc_count + (1 if not dry_run else 0))
    logger.info("sql pairs:     %d 条", sql_count)


# ─────────────────────────────────────────────────────────────────────────────

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true", help="只打印不写入")
    parser.add_argument("--layer", help="只处理某一层 ads/dwm/dwd/dim/dws")
    args = parser.parse_args()

    ingest(dry_run=args.dry_run, layer=args.layer)
