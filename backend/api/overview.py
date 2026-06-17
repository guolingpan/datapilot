"""
Data Warehouse Architecture Overview API.
Returns architecture summary: StarRocks layers, Flink jobs, Kafka topics, DolphinScheduler stats.
Layer table counts come from table_layer_mapping.json (fast, no Neo4j needed).
"""
from __future__ import annotations

import json
import os
from collections import defaultdict

from fastapi import APIRouter

router = APIRouter(prefix="/api/overview", tags=["overview"])

_DATA_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "data")

_LAYER_META = {
    "SRC": {"label": "SRC", "color": "#06b6d4", "desc": "埋点原始数据，Flink 实时写入"},
    "ODS": {"label": "ODS", "color": "#3b82f6", "desc": "贴源层，Flink CDC 实时写入"},
    "DWD": {"label": "DWD", "color": "#6366f1", "desc": "明细层，数据清洗与标准化"},
    "DWM": {"label": "DWM", "color": "#8b5cf6", "desc": "中间汇总层，轻度聚合"},
    "DWS": {"label": "DWS", "color": "#a855f7", "desc": "汇总层，跨域聚合宽表"},
    "ADS": {"label": "ADS", "color": "#ec4899", "desc": "应用层，对外提供 BI 报表 & API"},
    "DIM": {"label": "DIM", "color": "#14b8a6", "desc": "维度表，源自 ODS 实时派生"},
}

_SRC_TABLES = ["src.src_app_event_all", "src.src_app_audiences_event"]

_FLINK_JOBS = [
    {"name": "EntryPointAppEvent",      "source": "Kafka: ffff-app-appEventV1",      "sink": "StarRocks: src.src_app_event_all",      "type": "realtime"},
    {"name": "EntryPointAudienceEvent", "source": "Kafka: ffff-app-audiences-event", "sink": "StarRocks: src.src_app_audiences_event", "type": "realtime"},
    {"name": "EntryPointClickAdLpV1",   "source": "Kafka: ffff-app-bs-ad-click-lp",  "sink": "StarRocks: ods.ods_mg_click_ad_lp",     "type": "realtime"},
    {"name": "EntryPointClickAdLp",     "source": "Kafka: android-lp + ios-lp",       "sink": "StarRocks: ods.ods_mg_click_ad_lp",     "type": "realtime"},
    {"name": "EntryMain",               "source": "Kafka: ffff-app-appEventV1",       "sink": "Hive: src.src_app_event_all",           "type": "archive"},
    {"name": "EntryPointAudience",      "source": "Kafka: ffff-app-audiences-event",  "sink": "Hive: src.src_app_audiences_event",     "type": "archive"},
    {"name": "AwsEntryPointMulti",      "source": "Kafka: Flareflow_maxwell (CDC)",   "sink": "StarRocks: 动态多表映射",                "type": "cdc"},
]

_KAFKA_TOPICS = [
    "ffff-app-appEventV1",
    "ffff-app-audiences-event",
    "ffff-app-bs-ad-click-lp",
    "ffff-app-android-lp",
    "ffff-app-ios-lp",
    "Flareflow_maxwell",
]


def _load_layers() -> list[dict]:
    try:
        with open(os.path.join(_DATA_DIR, "table_layer_mapping.json"), encoding="utf-8") as f:
            mapping: dict[str, str] = json.load(f)
    except Exception:
        mapping = {}

    by_layer: dict[str, list[str]] = defaultdict(list)
    for table, layer in mapping.items():
        by_layer[layer.upper()].append(table)

    layers = []
    # SRC is not in the mapping file — use hardcoded values
    layers.append({
        "name": "src", "label": "SRC",
        "color": _LAYER_META["SRC"]["color"],
        "desc":  _LAYER_META["SRC"]["desc"],
        "count": len(_SRC_TABLES),
        "tables": _SRC_TABLES,
    })
    for key in ["ODS", "DWD", "DWM", "DWS", "ADS", "DIM"]:
        meta   = _LAYER_META[key]
        tables = sorted(by_layer.get(key, []))
        layers.append({
            "name":   key.lower(),
            "label":  meta["label"],
            "color":  meta["color"],
            "desc":   meta["desc"],
            "count":  len(tables),
            "tables": tables[:10],
        })
    return layers


@router.get("/summary")
async def get_overview_summary():
    return {
        "layers": _load_layers(),
        "flink": {
            "job_count": len(_FLINK_JOBS),
            "platform":  "StreamPark",
            "jobs":      _FLINK_JOBS,
        },
        "kafka": {
            "topic_count": len(_KAFKA_TOPICS),
            "topics":      _KAFKA_TOPICS,
            "cluster":     "bigdata-server-01/02/03:6667",
        },
        "dolphin": {
            "offline":  {"count": 125, "online": 120, "schedule": "T+1 每日凌晨", "engine": "Spark SQL / Python"},
            "realtime": {"count": 15,  "schedule": "小时级 + 日级混合",           "engine": "StarRocks SQL"},
        },
        "mysql":  {"source": "Flareflow 业务库", "sync": "Maxwell CDC 实时 + Spark 离线批量"},
        "spark":  {"queue": "YARN (auto)", "engine": "Spark SQL", "schedule": "DolphinScheduler T+1"},
        "hive":   {"ods_tables": 84, "engine": "Spark SQL on YARN", "schedule": "DolphinScheduler T+1"},
        "starrocks": {"fe": "us-feha:6033", "user": "dwuser"},
    }
