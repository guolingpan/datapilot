"""
Seed script: read data/lineage/flink_lineage_seed.json → Neo4j lineage graph.

节点 ID 命名约定（与其他 seed 脚本保持一致，防止跨系统同名表冲突）：
  mysql_db    →  mysql:{db_name}
  kafka_topic →  kafka:{topic_name}
  flink_job   →  flink:{streampark_task}
  sr_table    →  sr:{schema}.{table}  (e.g. sr:ods.ods_bs_app_report)
  hive_table  →  hive:{schema}.{table}  (seed_offline_lineage.py，离线 Hive 表)

同名表（如 ods.ods_bs_order）在 StarRocks(sr:) 和 Hive(hive:) 中是两个独立节点。
"""
from __future__ import annotations

import asyncio
import json
import os
import sys

# Allow running from project root
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backend.db.lineage_store import LineageStore

SEED_FILE = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "data", "lineage", "flink_lineage_seed.json",
)


def _mysql_id(db: str) -> str:
    return f"mysql:{db}"


def _kafka_id(topic: str) -> str:
    return f"kafka:{topic}"


def _flink_id(task: str) -> str:
    return f"flink:{task}"


def _sr_id(table: str) -> str:
    return f"sr:{table}"


async def seed(store: LineageStore) -> None:
    await store.init()

    with open(SEED_FILE, encoding="utf-8") as f:
        data = json.load(f)

    nodes: list[dict] = []
    edges: list[dict] = []

    def add_node(node_id, node_type, name, layer=None, description=None, meta_json=None):
        nodes.append({
            "id": node_id,
            "node_type": node_type,
            "name": name,
            "layer": layer,
            "description": description,
            "meta_json": meta_json,
        })

    def add_edge(source_id, target_id, edge_type=None, label=None):
        edges.append({
            "source_id": source_id,
            "target_id": target_id,
            "edge_type": edge_type,
            "label": label,
        })

    # ── Chain A: CDC ────────────────────────────────────────────────────────────
    chain_a = data["chains"]["chain_a_cdc"]
    kafka_topic_a = chain_a["kafka_topic"]
    kafka_a_id = _kafka_id(kafka_topic_a)
    add_node(kafka_a_id, "kafka_topic", kafka_topic_a,
             description=f"Broker: {chain_a['kafka_broker']} · 格式: {chain_a['data_format']}")

    # Single-table jobs
    for job in chain_a["single_table_jobs"]["jobs"]:
        task = job["streampark_task"]
        flink_id = _flink_id(task)
        mysql_db = job.get("mysql_db", "unknown")
        mysql_tables = job.get("mysql_tables", "unknown")
        sr_target = job.get("sr_target", "unknown")
        note = job.get("note", "")

        # MySQL source
        mysql_id = _mysql_id(mysql_db)
        add_node(mysql_id, "mysql_db", mysql_db, description=f"MySQL 数据库 ({mysql_db})")

        # Flink job
        add_node(flink_id, "flink_job", task,
                 description=f"单表 CDC Job · 源表: {mysql_tables}{' · ' + note if note else ''}",
                 meta_json=json.dumps({
                     "class": chain_a["single_table_jobs"]["flink_class"],
                     "running_days": job.get("running_days"),
                     "last_restart": job.get("last_restart"),
                     "partition_field": job.get("partition_field"),
                 }))

        # SR target
        if sr_target != "unknown":
            layer = sr_target.split(".")[0] if "." in sr_target else "ods"
            sr_id = _sr_id(sr_target)
            add_node(sr_id, "sr_table", sr_target, layer=layer,
                     description=f"StarRocks 目标表 ({task})")

        # Edges: MySQL → Kafka → Flink → SR
        add_edge(mysql_id, kafka_a_id, "cdc", "Maxwell CDC")
        add_edge(kafka_a_id, flink_id, "consume", "Kafka Consumer")
        if sr_target != "unknown":
            add_edge(flink_id, _sr_id(sr_target), "stream_load", "Stream Load / Upsert")

    # Multi-table job groups
    for group in chain_a["multi_table_jobs"]["groups"]:
        task = group["streampark_task"]
        flink_id = _flink_id(task)

        mappings_summary = ", ".join(m["desc"] for m in group["mappings"][:3])
        if len(group["mappings"]) > 3:
            mappings_summary += f" 等共 {len(group['mappings'])} 张表"

        add_node(flink_id, "flink_job", task,
                 description=f"多表 CDC 组 ({group['group_id']}) · {mappings_summary}",
                 meta_json=json.dumps({
                     "class": chain_a["multi_table_jobs"]["flink_class"],
                     "group_id": group["group_id"],
                     "table_count": len(group["mappings"]),
                     "running_days": group.get("running_days"),
                     "last_restart": group.get("last_restart"),
                 }))

        add_edge(kafka_a_id, flink_id, "consume", "Kafka Consumer Group")

        for mapping in group["mappings"]:
            mysql_db, mysql_table = mapping["mysql"].split(".", 1)
            sr_table = mapping["sr"]
            layer = sr_table.split(".")[0] if "." in sr_table else "ods"

            # MySQL DB node
            mysql_id = _mysql_id(mysql_db)
            add_node(mysql_id, "mysql_db", mysql_db, description=f"MySQL 数据库 ({mysql_db})")
            add_edge(mysql_id, kafka_a_id, "cdc", "Maxwell CDC")

            # SR target node
            sr_id = _sr_id(sr_table)
            add_node(sr_id, "sr_table", sr_table, layer=layer,
                     description=f"{mapping['desc']} ({task})")
            add_edge(flink_id, sr_id, "stream_load", "Stream Load / Upsert")

    # ── Chain B: Events ─────────────────────────────────────────────────────────
    chain_b = data["chains"]["chain_b_events"]

    for broker_key in ("broker_appevent_aws", "broker_appevent_aws_business"):
        broker = chain_b[broker_key]
        broker_name = broker["broker"]

        for job in broker["jobs"]:
            task = job["streampark_task"]
            flink_id = _flink_id(task)
            kafka_topic = job["kafka_topic"]
            kafka_id = _kafka_id(kafka_topic)
            sr_target = job["sr_target"]
            note = job.get("note", "")

            # Kafka topic node
            add_node(kafka_id, "kafka_topic", kafka_topic,
                     description=f"Broker: {broker_name}{' · ' + note if note else ''}")

            # Flink job node
            add_node(flink_id, "flink_job", task,
                     description=f"事件接入 Job · {job['flink_class']}{' · ' + note if note else ''}",
                     meta_json=json.dumps({
                         "class": job["flink_class"],
                         "consumer_group": job.get("consumer_group"),
                         "kafka_offset": job.get("kafka_offset"),
                         "running_days": job.get("running_days"),
                         "last_restart": job.get("last_restart"),
                         "source_repo": job.get("source_repo"),
                     }))

            # SR target node
            layer = sr_target.split(".")[0] if "." in sr_target else "src"
            sr_id = _sr_id(sr_target)
            add_node(sr_id, "sr_table", sr_target, layer=layer,
                     description=f"事件数据表 ({task})")

            # Edges: Kafka → Flink → SR
            add_edge(kafka_id, flink_id, "consume", "Stream Load")
            add_edge(flink_id, sr_id, "stream_load", "Stream Load")

    # Deduplicate nodes by id
    seen_ids: set[str] = set()
    unique_nodes = []
    for n in nodes:
        if n["id"] not in seen_ids:
            seen_ids.add(n["id"])
            unique_nodes.append(n)

    # Deduplicate edges
    seen_edges: set[str] = set()
    unique_edges = []
    for e in edges:
        key = f"{e['source_id']}→{e['target_id']}"
        if key not in seen_edges:
            seen_edges.add(key)
            unique_edges.append(e)

    print(f"Seeding {len(unique_nodes)} nodes and {len(unique_edges)} edges...")
    n_count = await store.bulk_upsert_nodes(unique_nodes)
    e_count = await store.bulk_upsert_edges(unique_edges)
    print(f"Done: {n_count} nodes, {e_count} edges written to lineage_nodes / lineage_edges")


async def main() -> None:
    store = LineageStore()
    await seed(store)
    await store.close()


if __name__ == "__main__":
    asyncio.run(main())
