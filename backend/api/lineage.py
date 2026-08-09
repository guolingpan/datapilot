"""
Lineage REST API.

GET  /api/lineage/table/{table_name}   → get G6 graph for a specific table
POST /api/lineage/analyze              → analyze uploaded SQL string
GET  /api/lineage/scan                 → trigger full directory scan & return stats
GET  /api/lineage/training             → schema training: inject DDL from StarRocks
"""
from __future__ import annotations

import asyncio
import logging
from typing import List, Optional

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException
from backend.api.auth import get_current_user, require_admin
from pydantic import BaseModel, Field

from backend.config import get_settings
from backend.core.sql_dialect import EXECUTION_DIALECT
from backend.db.session_store import get_session_store
from backend.db.starrocks import get_starrocks
from backend.models.lineage import G6LineageGraph, ManualLineagePatch, WarehouseType
from backend.services.lineage_service import (
    extract_lineage_from_directory,
    extract_lineage_from_directory_cached,
    extract_lineage_from_sql,
    invalidate_lineage_cache,
    lineage_events_to_g6,
    patches_to_lineage_events,
    preprocess_sql,
)
from backend.services.redis_service import (
    get_cached_ddls,
    set_cached_ddls,
    invalidate_ddl_cache,
)
from backend.services.vanna_service import get_vanna_service

logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/api/lineage", tags=["lineage"],
    dependencies=[Depends(get_current_user)],
)

# 异步 Schema 训练状态，供 GET /training/status 返回，前端轮询直至结束
_auto_ddl_state: dict = {
    "running": False,
    "result": None,   # 成功时: { "message": str, "tables_found": list, "training_data": dict }
    "error": None,    # 失败时: str，失败原因
}
_auto_ddl_lock = asyncio.Lock()   # 防止并发触发多次 auto-ddl


class SqlAnalyzeRequest(BaseModel):
    sql: str
    dialect: str = EXECUTION_DIALECT
    enable_column_lineage: bool = True
    # I-2-job: 可选调度任务关联字段
    dag_id: Optional[str] = Field(default=None, description="关联的 Airflow DAG ID")
    task_id: Optional[str] = Field(default=None, description="关联的 Airflow Task ID")
    executor: Optional[str] = Field(default=None, description="执行引擎：spark / starrocks / python")


class TrainingRequest(BaseModel):
    tables: Optional[List[str]] = None   # None = train all tables in configured DB
    documentation: Optional[str] = None


class GlossaryEntry(BaseModel):
    term: str          # 业务术语，如 "日活"
    table: str         # 对应表名，如 "dwm.dwm_user_active_1d"
    description: str   # 业务说明
    sample_sql: Optional[str] = None   # 示例 SQL


class GlossaryRequest(BaseModel):
    entries: List[GlossaryEntry]


# ── Endpoints ────────────────────────────────────────────────────────────────



@router.post("/analyze", response_model=G6LineageGraph)
async def analyze_sql(req: SqlAnalyzeRequest):
    """
    Analyze an arbitrary SQL string and return its lineage as a G6 graph.
    Useful for ad-hoc SQL analysis.
    Supports optional dag_id/task_id/executor for Job-level lineage correlation.
    """
    from backend.models.lineage import JobFacets
    try:
        processed = preprocess_sql(req.sql)
        events = extract_lineage_from_sql(
            sql=processed,
            dialect=req.dialect,
            namespace=req.dialect,
            warehouse=WarehouseType.REALTIME,
            enable_column_lineage=req.enable_column_lineage,
        )
    except Exception as exc:
        raise HTTPException(status_code=422, detail=f"SQL parse error: {exc}")

    if not events:
        raise HTTPException(status_code=422, detail="No lineage extracted from SQL")

    # Enrich job facets with scheduling metadata if provided (I-2-job)
    if req.dag_id or req.task_id or req.executor:
        for ev in events:
            ev.job.facets.dag_id = req.dag_id
            ev.job.facets.task_id = req.task_id
            ev.job.facets.executor = req.executor

    return lineage_events_to_g6(events, include_columns=req.enable_column_lineage)




@router.post("/training/ddl", dependencies=[Depends(require_admin)])
async def train_ddl_from_starrocks(req: TrainingRequest, background_tasks: BackgroundTasks):
    """
    Inject StarRocks table DDLs into Vanna's ChromaDB knowledge base.
    This enables Vanna to generate accurate SQL for your data warehouse.
    """
    sr = get_starrocks()
    vanna = get_vanna_service()

    async def _do_train():
        tables = req.tables
        if not tables:
            tables = await sr.get_tables()

        # 并行拉取各表 DDL，避免逐表串行等待
        ddl_results = await asyncio.gather(
            *(sr.get_create_table_ddl(table) for table in tables)
        )
        ddl_list = [ddl for ddl in ddl_results if ddl]

        count = await vanna.batch_train_ddl(ddl_list)

        if req.documentation:
            await vanna.train_documentation(req.documentation)

        logger.info("DDL training complete: %d tables", count)
        return count

    background_tasks.add_task(_do_train)
    return {
        "status": "training_started",
        "message": "DDL training started in background. Check /api/lineage/training/status for progress.",
    }


@router.get("/training/status")
async def training_status():
    """
    Return Vanna knowledge base stats and async auto-ddl job state.
    Frontend polls this until auto_ddl.running is false, then shows auto_ddl.result or auto_ddl.error.
    """
    vanna = get_vanna_service()
    counts = await vanna.get_training_data_count()
    return {
        "status": "ok",
        "training_data": counts,
        "auto_ddl": {
            "running": _auto_ddl_state["running"],
            "result": _auto_ddl_state["result"],
            "error": _auto_ddl_state["error"],
        },
    }


@router.post("/training/glossary", dependencies=[Depends(require_admin)])
async def train_glossary(req: GlossaryRequest):
    """
    注入业务词典：将"业务术语 → 表名 + 说明 + 示例 SQL"的映射训练进 Vanna 知识库。

    这是提升 SQL 生成准确率最直接的方式：
    - 告诉 AI "日活" 对应哪张表、哪个字段
    - 告诉 AI bitmap 字段如何查询
    - 提供标准示例 SQL，让 AI 学习正确的查询模式

    示例请求体：
    {
      "entries": [
        {
          "term": "日活",
          "table": "dwm.dwm_user_active_1d",
          "description": "日活跃用户数宽表。dt 为分区字段，dau 为 bitmap 类型需用 bitmap_count(dau) 查询实际人数。",
          "sample_sql": "SELECT dt, bitmap_count(dau) AS dau FROM dwm.dwm_user_active_1d WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)"
        }
      ]
    }
    """
    vanna = get_vanna_service()
    trained_docs = 0
    trained_sqls = 0

    for entry in req.entries:
        # 1. Train documentation: term + table + description
        doc = (
            f"业务术语【{entry.term}】对应表：{entry.table}。\n"
            f"{entry.description}"
        )
        await vanna.train_documentation(doc)
        trained_docs += 1

        # 2. Train sample SQL if provided
        if entry.sample_sql:
            question = f"查询{entry.term}"
            await vanna.train_sql(question=question, sql=entry.sample_sql)
            trained_sqls += 1

    counts = await vanna.get_training_data_count()
    return {
        "status": "ok",
        "message": f"成功训练 {trained_docs} 条业务文档，{trained_sqls} 条示例 SQL。",
        "training_data": counts,
    }


@router.post("/training/load-file-ddl", dependencies=[Depends(require_admin)])
async def load_ddl_from_file(file_path: str = "backend/data/all_ddls.json"):
    """
    从本地 JSON 文件加载 DDL 注入知识库（离线模式用）。
    文件格式：{"db.table": "CREATE TABLE ...", ...}

    Args:
        file_path: JSON 文件路径，默认为 backend/data/all_ddls.json

    Returns:
        成功时返回加载的表数和训练条数
    """
    import json
    from pathlib import Path

    # 路径穿越防护：只允许读取 backend/data/ 目录下的文件
    allowed_dir = (Path(__file__).parent.parent / "data").resolve()
    resolved_path = Path(file_path).resolve()
    if not str(resolved_path).startswith(str(allowed_dir)):
        raise HTTPException(
            status_code=403,
            detail=f"安全限制：仅允许读取 {allowed_dir} 目录下的文件"
        )

    if not resolved_path.exists():
        raise HTTPException(status_code=404, detail=f"文件不存在: {file_path}")

    try:
        ddl_map = json.loads(resolved_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        raise HTTPException(status_code=422, detail=f"JSON 解析失败: {exc}")

    if not isinstance(ddl_map, dict):
        raise HTTPException(status_code=422, detail="JSON 必须是对象格式：{\"table_name\": \"CREATE TABLE ...\", ...}")

    if not ddl_map:
        raise HTTPException(status_code=422, detail="DDL 文件为空")

    try:
        vanna = get_vanna_service()
        trained = await vanna.batch_train_ddl(list(ddl_map.values()))

        # 新增：缓存 DDL 到 Redis（离线模式提升性能）
        await set_cached_ddls(ddl_map)

        logger.info("Loaded %d tables from file, trained %d DDLs, cached in Redis", len(ddl_map), trained)
        return {
            "status": "ok",
            "message": f"从文件加载了 {len(ddl_map)} 张表，训练了 {trained} 条 DDL，已缓存到 Redis。",
            "tables": list(ddl_map.keys()),
        }
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"DDL 训练失败: {exc}")


async def _run_auto_ddl_async() -> None:
    """Run in asyncio task: fetch DDLs from StarRocks or file and train Vanna. Updates _auto_ddl_state when done."""
    import json
    from pathlib import Path

    _auto_ddl_state["running"] = True
    _auto_ddl_state["result"] = None
    _auto_ddl_state["error"] = None
    try:
        vanna = get_vanna_service()
        settings = get_settings()
        sr = get_starrocks()

        # 离线模式：从文件加载 DDL
        if settings.starrocks_offline_mode:
            file_path = Path("backend/data/all_ddls.json")
            if not file_path.exists():
                _auto_ddl_state["error"] = (
                    "离线模式：未找到 backend/data/all_ddls.json，"
                    "请先提供 DDL 文件。可通过 POST /api/lineage/training/load-file-ddl 加载。"
                )
                logger.warning("auto-ddl offline mode: DDL file not found")
                return
            try:
                ddl_map = json.loads(file_path.read_text(encoding="utf-8"))
            except json.JSONDecodeError as exc:
                _auto_ddl_state["error"] = f"离线模式：DDL 文件 JSON 格式错误: {exc}"
                logger.warning("auto-ddl offline mode: JSON parse error: %s", exc)
                return
        else:
            # 在线模式：从 StarRocks 拉取 DDL
            try:
                # 如果配置了 lineage_databases 则扫描指定库，否则扫描所有用户库
                target_dbs = settings.starrocks_lineage_databases
                if not target_dbs:
                    all_dbs = await sr.get_databases()
                    system_dbs = {'information_schema', 'mysql', 'sys', '__internal_schema'}
                    target_dbs = [db for db in all_dbs if db not in system_dbs]
                ddl_map = await sr.get_all_ddls(databases=target_dbs)
                # The lineage UI reads this local snapshot. Keeping training and
                # UI metadata in the same UTF-8 source prevents stale/corrupt
                # comments from surviving a successful StarRocks sync.
                _persist_ddl_snapshot(ddl_map)
            except Exception as exc:
                _auto_ddl_state["error"] = f"无法连接 StarRocks 获取 DDL: {exc}。请检查连接配置。"
                logger.warning("auto-ddl failed (get DDL): %s", exc)
                return

        if not ddl_map:
            db = get_settings().starrocks_database
            _auto_ddl_state["error"] = f"未找到任何表 (数据库: {db})。请检查配置。"
            return

        try:
            trained_count = await vanna.batch_train_ddl(list(ddl_map.values()))

            # 新增：缓存 DDL 到 Redis
            await set_cached_ddls(ddl_map)

            status = await vanna.get_training_data_count()
            source = "离线文件" if settings.starrocks_offline_mode else "StarRocks"
            _auto_ddl_state["result"] = {
                "message": f"成功从 {source} 加载 {len(ddl_map)} 张表的 DDL，训练了 {trained_count} 条，已缓存到 Redis。",
                "tables_found": list(ddl_map.keys()),
                "training_data": status,
            }
            logger.info("auto-ddl completed: %d tables trained from %s, cached in Redis", trained_count, source)
        except Exception as exc:
            _auto_ddl_state["error"] = str(exc)
            logger.warning("auto-ddl failed (train): %s", exc)
    finally:
        _auto_ddl_state["running"] = False


# ── Lineage Patch Endpoints (VI-patch) ────────────────────────────────────────

class PatchCreateRequest(BaseModel):
    source_table: str
    target_table: str
    description: str = ""
    tool: str = "manual"
    created_by: str = "admin"


@router.get("/patches", summary="列出所有手动血缘补丁")
async def list_patches(active_only: bool = False):
    store = get_session_store()
    patches = await store.list_patches(active_only=active_only)
    return {"patches": [p.model_dump() for p in patches], "total": len(patches)}


@router.post("/patches", summary="新增手动血缘补丁", dependencies=[Depends(require_admin)])
async def create_patch(req: PatchCreateRequest):
    patch = ManualLineagePatch(
        source_table=req.source_table,
        target_table=req.target_table,
        description=req.description,
        tool=req.tool,
        created_by=req.created_by,
    )
    store = get_session_store()
    created = await store.create_patch(patch)
    # Invalidate cached lineage so next query picks up new patch
    invalidate_lineage_cache()
    return {"status": "created", "patch": created.model_dump()}


@router.delete("/patches/{patch_id}", summary="删除手动血缘补丁", dependencies=[Depends(require_admin)])
async def delete_patch(patch_id: str):
    store = get_session_store()
    ok = await store.delete_patch(patch_id)
    if not ok:
        raise HTTPException(status_code=404, detail=f"Patch '{patch_id}' not found")
    invalidate_lineage_cache()
    return {"status": "deleted", "id": patch_id}


@router.patch("/patches/{patch_id}", summary="启用/禁用手动血缘补丁", dependencies=[Depends(require_admin)])
async def toggle_patch(patch_id: str, active: bool = True):
    store = get_session_store()
    ok = await store.toggle_patch(patch_id, active)
    if not ok:
        raise HTTPException(status_code=404, detail=f"Patch '{patch_id}' not found")
    invalidate_lineage_cache()
    return {"status": "updated", "id": patch_id, "active": active}


# ── Lazy Neighbor Loading (IV-1-lazy) ─────────────────────────────────────────

@router.get("/neighbors/{table_name}", response_model=G6LineageGraph,
            summary="按需获取指定表的 N 跳邻居节点（懒加载）")
async def get_neighbors(
    table_name: str,
    depth: int = 1,
    direction: str = "both",   # "upstream" | "downstream" | "both"
):
    """
    返回以 table_name 为中心、depth 跳范围内的血缘子图。
    前端 G6 点击节点时调用，将返回数据通过 graph.addData() 动态合入图谱，
    实现真正的懒加载——无需一次性返回整个血缘全图。
    """
    settings = get_settings()
    all_events = []

    for scan_dir, _ in [
        (settings.bigdata_realtime_dir, WarehouseType.REALTIME),
        (settings.bigdata_batch_dir, WarehouseType.BATCH),
    ]:
        try:
            batch = extract_lineage_from_directory_cached(scan_dir, enable_column_lineage=False)
            for result in batch.results:
                all_events.extend(result.events)
        except Exception as exc:
            logger.warning("Neighbor scan failed for %s: %s", scan_dir, exc)

    # Merge manual patches
    try:
        store = get_session_store()
        patches = await store.list_patches(active_only=True)
        all_events.extend(patches_to_lineage_events(patches))
    except Exception as exc:
        logger.warning("Patch load failed during neighbor query: %s", exc)

    # Build adjacency maps
    upstream: dict[str, set[str]] = {}    # target → {sources}
    downstream: dict[str, set[str]] = {}  # source  → {targets}

    for ev in all_events:
        out_names = {ds.name for ds in ev.outputs}
        in_names = {ds.name for ds in ev.inputs}
        for out in out_names:
            upstream.setdefault(out, set()).update(in_names)
        for inp in in_names:
            downstream.setdefault(inp, set()).update(out_names)

    # BFS to collect nodes within `depth` hops
    visited: set[str] = {table_name}
    frontier: set[str] = {table_name}

    for _ in range(max(1, depth)):
        next_frontier: set[str] = set()
        if direction in ("upstream", "both"):
            for node in frontier:
                for nb in upstream.get(node, set()):
                    if nb not in visited:
                        next_frontier.add(nb)
        if direction in ("downstream", "both"):
            for node in frontier:
                for nb in downstream.get(node, set()):
                    if nb not in visited:
                        next_frontier.add(nb)
        visited.update(next_frontier)
        frontier = next_frontier
        if not frontier:
            break

    # Filter events to only those involving visited nodes
    neighbor_events = [
        ev for ev in all_events
        if any(ds.name in visited for ds in ev.inputs + ev.outputs)
    ]

    if not neighbor_events:
        return G6LineageGraph(nodes=[], edges=[], target_table=table_name)

    g6 = lineage_events_to_g6(neighbor_events, include_columns=False)
    g6.target_table = table_name
    return g6


@router.post("/training/auto-ddl", dependencies=[Depends(require_admin)])
async def auto_train_ddl():
    """
    一键自动训练：从 StarRocks 拉取所有表的 DDL 并注入 Vanna 知识库。
    异步执行：接口立即返回，训练在后台进行；前端通过 GET /api/lineage/training/status 轮询
    直至 auto_ddl.running 为 false，再根据 auto_ddl.result（成功）或 auto_ddl.error（失败原因）展示。

    推荐在以下情况使用：
    - 首次部署后
    - StarRocks 新增/修改表后
    - AI 生成的 SQL 出现 "Unknown table" 错误时
    """
    if _auto_ddl_state["running"]:
        return {
            "status": "started",
            "message": "训练已在后台进行中，请通过状态轮询查看进度。",
            "auto_ddl": {"running": True, "result": None, "error": None},
        }
    # 用锁保护 check-and-set，防止并发请求同时触发两次训练
    async with _auto_ddl_lock:
        if _auto_ddl_state["running"]:
            return {
                "status": "started",
                "message": "训练已在后台进行中，请通过状态轮询查看进度。",
                "auto_ddl": {"running": True, "result": None, "error": None},
            }
        # 清空上次结果，避免前端轮询到旧结果误判为本次完成
        _auto_ddl_state["result"] = None
        _auto_ddl_state["error"] = None
        asyncio.create_task(_run_auto_ddl_async())
    return {
        "status": "started",
        "message": "训练已启动，请稍后查看状态。",
        "auto_ddl": {"running": True, "result": None, "error": None},
    }


# ── 指标目录 API ──────────────────────────────────────────────────────────────

import json as _json
from pathlib import Path as _Path

_LINEAGE_DIR = _Path(__file__).parent.parent / "data/metric_lineage"

# ── _index.json mtime 缓存（文件不变则不重读）─────────────────────────────
_metric_index_cache: Optional[list] = None
_metric_index_mtime: float = 0.0


def _load_metric_index() -> list:
    """Load metric _index.json with mtime-based caching."""
    global _metric_index_cache, _metric_index_mtime
    index_path = _LINEAGE_DIR / "_index.json"
    try:
        mtime = index_path.stat().st_mtime
    except OSError:
        mtime = 0.0
    if _metric_index_cache is None or mtime != _metric_index_mtime:
        try:
            _metric_index_cache = _json.loads(index_path.read_text(encoding="utf-8"))
            _metric_index_mtime = mtime
        except Exception:
            _metric_index_cache = []
    return _metric_index_cache


@router.get("/metrics/catalog")
async def get_metric_catalog(layer: Optional[str] = None):
    """
    返回全量指标目录。
    ?layer=ads  只返回 ads 层
    """
    index_path = _LINEAGE_DIR / "_index.json"
    if not index_path.exists():
        raise HTTPException(status_code=404, detail="指标索引未生成，请先运行 parse_etl_lineage.py")

    index = list(_load_metric_index())
    if layer:
        index = [r for r in index if r.get("layer") == layer]

    # 按层分组
    by_layer: dict = {}
    for item in index:
        if not item.get("target_table"):
            continue
        l = item.get("layer", "other")
        by_layer.setdefault(l, []).append({
            "table": item["target_table"],
            "layer": l,
            "source_tables": item.get("source_tables", []),
            "parse_error": bool(item.get("parse_error")),
        })

    return {
        "total": sum(len(v) for v in by_layer.values()),
        "by_layer": by_layer,
    }


@router.get("/metrics/{table_name}")
async def get_metric_detail(table_name: str):
    """
    返回单个指标的完整血缘报告。
    table_name: 可以是全名（ads.ads_bi_user_dau_composition_1d）或短名（ads_bi_user_dau_composition_1d）
    """
    # 在索引里找文件名
    index_path = _LINEAGE_DIR / "_index.json"
    if not index_path.exists():
        raise HTTPException(status_code=404, detail="指标索引未生成")

    index = _load_metric_index()

    # 匹配：支持全名或短名
    matched = None
    for item in index:
        t = item.get("target_table", "")
        short = t.split(".")[-1] if "." in t else t
        if t == table_name or short == table_name or short == table_name.split(".")[-1]:
            matched = item
            break

    if not matched:
        raise HTTPException(status_code=404, detail=f"未找到指标：{table_name}")

    # 读取 JSON 和 MD
    file_stem = _Path(matched["file"]).stem
    json_path = _LINEAGE_DIR / f"{file_stem}.json"
    md_path   = _LINEAGE_DIR / f"{file_stem}.md"

    detail: dict = {"meta": matched}
    if json_path.exists():
        detail["lineage"] = _json.loads(json_path.read_text())
    if md_path.exists():
        detail["report_md"] = md_path.read_text()

    return detail


@router.get("/metrics/{table_name}/lineage_text")
async def get_metric_lineage_text(table_name: str):
    """返回纯文本血缘报告，便于前端渲染 Markdown"""
    detail = await get_metric_detail(table_name)
    return {"table": table_name, "report": detail.get("report_md", "暂无血缘报告")}


@router.get("/metrics/{table_name}/fields")
async def get_table_metric_fields(table_name: str):
    """Return field-level dimensions and metrics for one metric-bearing table."""
    detail = await get_metric_detail(table_name)
    lineage = detail.get("lineage") or {}
    final_select = lineage.get("final_select") or {}
    outputs = final_select.get("output_metrics") or []
    enrichment = lineage.get("business_enrichment") or {}
    meanings = enrichment.get("metric_meanings") or {}
    target_table = (detail.get("meta") or {}).get("target_table", table_name)
    ddls = _load_ddls()
    ddl = ddls.get(target_table) or ddls.get(target_table.split(".")[-1]) or ""
    column_definitions = {
        column["name"]: column.get("comment", "")
        for column in _parse_columns(ddl)
    }

    # GROUP BY uses positional indexes in most generated reports. Fields in
    # those positions are dimensions even when their SQL expression is complex.
    group_positions = []
    for item in final_select.get("group_by") or []:
        try:
            group_positions.append(int(str(item)))
        except (TypeError, ValueError):
            continue
    dimension_count = max(group_positions, default=0)

    dimensions = []
    metrics = []
    for index, output in enumerate(outputs, start=1):
        name = output.get("name", "")
        expression = output.get("expression", "")
        if not name:
            continue
        is_dimension = index <= dimension_count or not bool(output.get("is_aggregate"))
        item = {
            "name": name,
            # Curated business meanings take precedence; DDL comments provide
            # broad coverage for the remaining fields.
            "definition": _clean_metadata_text(
                meanings.get(name) or column_definitions.get(name.lower(), "")
            ),
            "expression": expression,
            "aggregation": _extract_metric_aggregation(expression),
            "source_fields": sorted(set(_re.findall(r"\b([a-zA-Z_]\w*\.[a-zA-Z_]\w*)\b", expression))),
        }
        if is_dimension:
            # Operational timestamps/constants are attributes, not analysis dimensions.
            if name not in {"create_time", "update_time", "cost_update_time"}:
                dimensions.append(item)
        else:
            metrics.append(item)

    return {
        "table": target_table,
        "summary": enrichment.get("summary", ""),
        "dimensions": dimensions,
        "metrics": metrics,
        "filters": enrichment.get("filter_meanings") or [],
        "total": len(metrics),
    }


def _extract_metric_aggregation(expression: str) -> str:
    funcs = _re.findall(
        r"\b(SUM|MAX|MIN|AVG|COUNT|BITMAP_UNION|BITMAP_COUNT|COUNT_DISTINCT|APPROX_COUNT_DISTINCT)\s*\(",
        expression,
        _re.IGNORECASE,
    )
    unique = list(dict.fromkeys(func.upper() for func in funcs))
    return " + ".join(unique) if unique else "EXPRESSION"


# ── Persistent lineage graph (MySQL-backed, Kafka/Flink depth) ────────────────

@router.get("/graph/search")
async def search_lineage_nodes(q: str, limit: int = 500):
    """
    Search lineage nodes by name keyword.
    Returns nodes of all types: sr_table, kafka_topic, flink_job, mysql_db, etc.
    """
    from backend.db.lineage_store import get_lineage_store
    try:
        store = get_lineage_store()
        nodes = await store.search_nodes(q.strip(), limit=limit)
        return {"nodes": nodes, "total": len(nodes)}
    except Exception as exc:
        logger.warning("Lineage graph search failed: %s", exc)
        raise HTTPException(status_code=500, detail=f"血缘搜索失败: {exc}")


@router.get("/graph-downstream/{node_id:path}")
async def get_node_direct_downstream(node_id: str):
    """
    Get 1-hop downstream nodes for a given node (lazy expand).
    Returns only the direct children, no recursive traversal.
    """
    from backend.db.lineage_store import get_lineage_store
    try:
        store = get_lineage_store()
        nodes = await store.get_direct_downstream(node_id)
        return {"nodes": nodes, "total": len(nodes)}
    except Exception as exc:
        logger.warning("Lineage downstream get failed for %s: %s", node_id, exc)
        raise HTTPException(status_code=500, detail=f"下游查询失败: {exc}")


@router.get("/graph/{node_id:path}")
async def get_node_lineage(
    node_id: str,
    depth: int = 6,
    direction: str = "upstream",
    downstream_depth: int = 1,
):
    """
    Get lineage graph for a node.
    direction=upstream (default): upstream + downstream_depth hops downstream.
    direction=both: bidirectional (legacy).
    downstream_depth=1: only stubs (1-hop downstream returned separately).
    downstream_depth>1: downstream nodes merged into main graph up to that depth.
    """
    from backend.db.lineage_store import get_lineage_store
    try:
        store = get_lineage_store()
        if direction == "both":
            nodes, edges = await store.get_full_lineage(node_id, depth=depth)
        elif direction == "downstream":
            nodes, edges = await store.get_downstream_lineage(node_id, depth=downstream_depth)
        else:  # upstream
            nodes, edges = await store.get_upstream_lineage(node_id, depth=depth)
            if downstream_depth > 1:
                down_nodes, down_edges = await store.get_downstream_lineage(node_id, depth=downstream_depth)
                existing_ids = {n["id"] for n in nodes}
                for n in down_nodes:
                    if n["id"] not in existing_ids:
                        nodes.append(n)
                        existing_ids.add(n["id"])
                existing_edge_keys = {(e["source_id"], e["target_id"]) for e in edges}
                for e in down_edges:
                    key = (e["source_id"], e["target_id"])
                    if key not in existing_edge_keys:
                        edges.append(e)
                        existing_edge_keys.add(key)

        if not nodes:
            raise HTTPException(status_code=404, detail=f"节点不存在或无血缘数据: {node_id}")
        return {"nodes": nodes, "edges": edges, "center_node_id": node_id}
    except HTTPException:
        raise
    except Exception as exc:
        logger.warning("Lineage graph get failed for %s: %s", node_id, exc)
        raise HTTPException(status_code=500, detail=f"血缘查询失败: {exc}")


import re as _re
import os as _os
import threading as _threading

_ALL_DDLS_PATH = _os.path.join(_os.path.dirname(_os.path.dirname(__file__)), "data", "all_ddls.json")
_ddls_cache: dict | None = None
_ddls_mtime: float = 0.0
_ddls_lock = _threading.Lock()

def _load_ddls() -> dict:
    global _ddls_cache, _ddls_mtime
    # Check if file has been modified since last load
    try:
        mtime = _os.path.getmtime(_ALL_DDLS_PATH)
    except OSError:
        mtime = 0.0
    if _ddls_cache is None or mtime != _ddls_mtime:
        with _ddls_lock:
            # Double-check after acquiring lock
            if _ddls_cache is None or mtime != _ddls_mtime:
                import json as _json
                try:
                    with open(_ALL_DDLS_PATH, encoding="utf-8") as f:
                        _ddls_cache = _json.load(f)
                    _ddls_mtime = mtime
                except Exception:
                    _ddls_cache = {}
    return _ddls_cache


def _persist_ddl_snapshot(ddl_map: dict) -> None:
    """Atomically persist a UTF-8 DDL snapshot and invalidate the memory cache."""
    global _ddls_cache, _ddls_mtime
    import json as _json
    from pathlib import Path as _Path

    target = _Path(_ALL_DDLS_PATH)
    temp = target.with_suffix(".json.tmp")
    target.parent.mkdir(parents=True, exist_ok=True)
    temp.write_text(
        _json.dumps(ddl_map, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    _os.replace(temp, target)
    _ddls_cache = dict(ddl_map)
    _ddls_mtime = target.stat().st_mtime


def _clean_metadata_text(value: object) -> str:
    """Hide irrecoverably damaged source text instead of leaking mojibake to UI."""
    text = "" if value is None else str(value)
    if "\ufffd" in text or "锟斤拷" in text:
        return "字段注释编码异常，请点击左下角“同步”重新获取元数据"
    return _re.sub(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]", "", text)

_COL_LINE_RE = _re.compile(
    r'^\s*`(\w+)`\s+([a-zA-Z]+(?:\([^)]+\))?)',
    _re.IGNORECASE,
)
_COMMENT_RE = _re.compile(r'COMMENT\s+["\']([^"\']*)["\']', _re.IGNORECASE)
_SKIP_NAMES = {"primary", "key", "index", "unique", "partition", "duplicate", "distributed", "order", "properties"}


def _parse_columns(ddl: str) -> list[dict]:
    cols = []
    for line in ddl.split("\n"):
        m = _COL_LINE_RE.match(line)
        if not m:
            continue
        name = m.group(1).lower()
        if name in _SKIP_NAMES:
            continue
        cm = _COMMENT_RE.search(line)
        cols.append({
            "name": name,
            "type": m.group(2).lower(),
            "comment": _clean_metadata_text(cm.group(1) if cm else ""),
        })
    return cols


@router.get("/columns")
async def get_table_columns_batch(tables: str = ""):
    """
    Batch-fetch column metadata for a list of schema.table names.
    ?tables=ads.ads_core_metrics,dwd.dwd_trade_bs_order_view
    Returns { "ads.ads_core_metrics": [{name, type, comment}, ...], ... }
    """
    if not tables.strip():
        return {}
    ddls = _load_ddls()
    result: dict[str, list] = {}
    for table in tables.split(","):
        table = table.strip()
        if not table:
            continue
        ddl = ddls.get(table) or ddls.get(table.split(".")[-1] if "." in table else table)
        result[table] = _parse_columns(ddl) if ddl else []
    return result


@router.get("/column/{node_id:path}")
async def get_column_lineage(
    node_id: str,
    col: str,
    direction: str = "upstream",
    max_depth: int = 10,
):
    """
    Trace a single column's full lineage chain through col_map edges.

    Returns a list of steps from the starting table to the root source:
    [{table_id, table_name, node_type, layer, col, terminal, reason}]
    """
    from backend.db.lineage_store import get_lineage_store
    if not col.strip():
        raise HTTPException(status_code=400, detail="col 参数不能为空")
    if direction not in ("upstream", "downstream"):
        raise HTTPException(status_code=400, detail="direction 必须是 upstream 或 downstream")
    try:
        store = get_lineage_store()
        chain = await store.get_column_lineage(
            node_id=node_id,
            col_name=col.strip(),
            direction=direction,
            max_depth=max_depth,
        )
        if not chain:
            raise HTTPException(status_code=404, detail=f"节点不存在或无字段血缘数据: {node_id}")
        return {"node_id": node_id, "col": col, "direction": direction, "chain": chain}
    except HTTPException:
        raise
    except Exception as exc:
        logger.warning("Column lineage failed for %s.%s: %s", node_id, col, exc)
        raise HTTPException(status_code=500, detail=f"字段血缘查询失败: {exc}")


@router.get("/column-graph/{node_id:path}")
async def get_column_graph(
    node_id: str,
    depth: int = 3,
):
    """
    Field-level lineage graph for a table node.

    Returns table groups (with all DDL columns) and field-level edges (with transform_type).
    col_edge IDs use format: "col:{table_id}__{col_name}"
    """
    from backend.db.lineage_store import get_lineage_store
    try:
        store = get_lineage_store()
        raw = await store.get_column_graph(node_id=node_id, depth=depth)
        if not raw:
            raise HTTPException(status_code=404, detail=f"节点不存在或无血缘数据: {node_id}")

        ddls = _load_ddls()

        table_groups = []
        for table in raw["tables"]:
            table_name = table["name"]
            ddl = ddls.get(table_name) or ddls.get(
                table_name.split(".")[-1] if "." in table_name else table_name
            )
            col_nodes = _parse_columns(ddl) if ddl else []
            table_groups.append({
                "table_id":   table["id"],
                "table_name": table_name,
                "layer":      table.get("layer"),
                "node_type":  table.get("node_type"),
                "col_nodes":  col_nodes,
            })

        col_edges = [
            {
                "source":         f"col:{e['source_table']}__{e['source_col']}",
                "target":         f"col:{e['target_table']}__{e['target_col']}",
                "source_table":   e["source_table"],
                "target_table":   e["target_table"],
                "source_col":     e["source_col"],
                "target_col":     e["target_col"],
                "transform_type": e["transform_type"],
            }
            for e in raw["raw_col_edges"]
        ]

        return {
            "center_node_id": node_id,
            "table_groups":   table_groups,
            "col_edges":      col_edges,
        }
    except HTTPException:
        raise
    except Exception as exc:
        logger.warning("Column graph failed for %s: %s", node_id, exc)
        raise HTTPException(status_code=500, detail=f"字段图谱查询失败: {exc}")
