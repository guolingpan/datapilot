"""
Data Warehouse Architecture Overview API.
Returns architecture summary: StarRocks layers, Flink jobs, Kafka topics, DolphinScheduler stats.

Data sources (both mtime-cached, no external service needed):
- backend/data/overview.json           — layer meta / src tables / flink jobs / kafka topics / 静态统计
- backend/data/table_layer_mapping.json — layer → tables mapping (counts)
"""
from __future__ import annotations

import json
import logging
import os
from collections import defaultdict
from datetime import datetime, timezone

from fastapi import APIRouter, Depends
from backend.agent.experts import list_experts
from backend.api.auth import get_current_user

logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/api/overview", tags=["overview"], dependencies=[Depends(get_current_user)]
)


@router.get("/experts")
async def get_experts():
    """Return server-owned expert capabilities for UI discovery."""
    return {"experts": list_experts()}

_DATA_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "data")
_OVERVIEW_PATH = os.path.join(_DATA_DIR, "overview.json")
_MAPPING_PATH = os.path.join(_DATA_DIR, "table_layer_mapping.json")

# ── overview.json 缓存（mtime 驱动，文件不变则不重读）──────────────────────────
_overview_cache: dict | None = None
_overview_mtime: float = 0.0


def _load_overview() -> dict:
    """Load overview.json with mtime-based caching. Returns {} if unreadable."""
    global _overview_cache, _overview_mtime

    try:
        mtime = os.path.getmtime(_OVERVIEW_PATH)
    except OSError:
        mtime = 0.0

    if _overview_cache is None or mtime != _overview_mtime:
        try:
            with open(_OVERVIEW_PATH, encoding="utf-8") as f:
                _overview_cache = json.load(f)
        except Exception as exc:
            logger.warning("overview.json load failed (using empty config): %s", exc)
            _overview_cache = {}
        _overview_mtime = mtime

    return _overview_cache


# ── layers 缓存（mtime 驱动，文件不变则不重读）────────────────────────────────
_layers_cache: list[dict] | None = None
_layers_mtime: float = 0.0


def _load_layers() -> list[dict]:
    global _layers_cache, _layers_mtime

    try:
        mtime = os.path.getmtime(_MAPPING_PATH)
    except OSError:
        mtime = 0.0

    if _layers_cache is None or mtime != _layers_mtime:
        try:
            with open(_MAPPING_PATH, encoding="utf-8") as f:
                mapping: dict[str, str] = json.load(f)
        except Exception:
            mapping = {}

        cfg = _load_overview()
        layer_meta: dict = cfg.get("layer_meta", {})
        # SRC 不在 mapping 文件里 — 用 overview.json 中的固定表清单
        src_tables: list[str] = cfg.get("src_tables", [])

        by_layer: dict[str, list[str]] = defaultdict(list)
        for table, layer in mapping.items():
            by_layer[layer.upper()].append(table)

        layers: list[dict] = []
        src_meta = layer_meta.get("SRC", {})
        layers.append({
            "name": "src", "label": "SRC",
            "color": src_meta.get("color", "#06b6d4"),
            "desc":  src_meta.get("desc", ""),
            "count": len(src_tables),
            "tables": src_tables,
        })
        for key in ["ODS", "DWD", "DWM", "DWS", "ADS", "DIM"]:
            meta   = layer_meta.get(key, {})
            tables = sorted(by_layer.get(key, []))
            layers.append({
                "name":   key.lower(),
                "label":  meta.get("label", key),
                "color":  meta.get("color", "#64748b"),
                "desc":   meta.get("desc", ""),
                "count":  len(tables),
                "tables": tables[:10],
            })
        _layers_cache = layers
        _layers_mtime = mtime

    return _layers_cache


@router.get("/summary")
async def get_overview_summary():
    cfg = _load_overview()
    flink_cfg = cfg.get("flink", {})
    kafka_cfg = cfg.get("kafka", {})
    flink_jobs = flink_cfg.get("jobs", [])
    kafka_topics = kafka_cfg.get("topics", [])

    source_paths = [_OVERVIEW_PATH, _MAPPING_PATH]
    source_mtimes = [os.path.getmtime(path) for path in source_paths if os.path.exists(path)]
    metadata_status = {
        "source": "local_snapshot",
        "status": "ready" if len(source_mtimes) == len(source_paths) else "partial",
        "version": str(int(max(source_mtimes))) if source_mtimes else "missing",
        "synced_at": (
            datetime.fromtimestamp(max(source_mtimes), tz=timezone.utc).isoformat()
            if source_mtimes else None
        ),
        "message": "正式环境未连接时展示本地持久化快照",
    }
    return {
        "layers": _load_layers(),
        "flink": {
            "job_count": len(flink_jobs),
            "platform":  flink_cfg.get("platform", ""),
            "jobs":      flink_jobs,
        },
        "kafka": {
            "topic_count": len(kafka_topics),
            "topics":      kafka_topics,
            "cluster":     kafka_cfg.get("cluster", ""),
        },
        "dolphin":   cfg.get("dolphin", {}),
        "mysql":     cfg.get("mysql", {}),
        "spark":     cfg.get("spark", {}),
        "hive":      cfg.get("hive", {}),
        "starrocks": cfg.get("starrocks", {}),
        "metadata_status": metadata_status,
    }
