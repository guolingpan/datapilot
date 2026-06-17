"""
OpenLineage-compatible data models for SQL lineage events.

Spec reference:
  https://openlineage.io/spec/1-0-5/OpenLineage.json
  https://openlineage.io/spec/facets/1-0-2/ColumnLineageDatasetFacet.json
"""

from __future__ import annotations

from datetime import datetime, timezone
from enum import Enum
from typing import Any, Dict, List, Optional
from uuid import uuid4

from pydantic import BaseModel, ConfigDict, Field


# ---------------------------------------------------------------------------
# Enums
# ---------------------------------------------------------------------------

class EventType(str, Enum):
    START = "START"
    RUNNING = "RUNNING"
    COMPLETE = "COMPLETE"
    ABORT = "ABORT"
    FAIL = "FAIL"
    OTHER = "OTHER"


class LayerType(str, Enum):
    """数仓分层标识，便于前端渲染不同颜色节点"""
    ODS = "ods"
    DWD = "dwd"
    DWM = "dwm"
    DWS = "dws"
    ADS = "ads"
    DIM = "dim"
    UNKNOWN = "unknown"


class WarehouseType(str, Enum):
    BATCH = "batch"       # batchdatawarehouse (Spark/Hive)
    REALTIME = "realtime" # RealtimeDataWareHouse (StarRocks)
    UNKNOWN = "unknown"


# ---------------------------------------------------------------------------
# Column-level lineage facet (OpenLineage ColumnLineageDatasetFacet)
# ---------------------------------------------------------------------------

class InputColumnRef(BaseModel):
    """引用的上游列"""
    model_config = ConfigDict(frozen=True)

    namespace: str = Field(description="数据集命名空间，如 starrocks 或 spark")
    name: str = Field(description="完整表名，如 dwd.dwd_trade_bs_order_view")
    field: str = Field(description="列名")

    def __hash__(self) -> int:
        return hash((self.namespace, self.name, self.field))


class ColumnLineageField(BaseModel):
    """单列的血缘：输出列 → 上游列列表"""
    inputFields: List[InputColumnRef] = Field(default_factory=list)
    transformationType: Optional[str] = Field(
        default=None,
        description="转换类型：IDENTITY/AGGREGATION/TRANSFORMATION/UNKNOWN"
    )
    transformationDescription: Optional[str] = Field(
        default=None,
        description="转换描述，如 count(user_id)、sum(dollar)"
    )


class ColumnLineageDatasetFacet(BaseModel):
    """OpenLineage ColumnLineageDatasetFacet"""
    model_config = ConfigDict(populate_by_name=True)

    producer: str = Field(
        default="https://github.com/your-org/datapilot",
        alias="_producer",
    )
    schemaURL: str = Field(
        default="https://openlineage.io/spec/facets/1-0-2/ColumnLineageDatasetFacet.json",
        alias="_schemaURL",
    )
    fields: Dict[str, ColumnLineageField] = Field(
        default_factory=dict,
        description="key=输出列名, value=血缘信息"
    )


# ---------------------------------------------------------------------------
# Dataset (table) models
# ---------------------------------------------------------------------------

class DatasetFacets(BaseModel):
    columnLineage: Optional[ColumnLineageDatasetFacet] = None
    # 预留扩展：dataQuality、schema 等 facet
    extra: Dict[str, Any] = Field(default_factory=dict)


class Dataset(BaseModel):
    """OpenLineage Dataset"""
    namespace: str = Field(description="如 starrocks / spark")
    name: str = Field(description="schema.table_name，如 dwm.dwm_trade_user_order_1d")
    facets: DatasetFacets = Field(default_factory=DatasetFacets)

    # 扩展字段（非 OpenLineage 标准，供前端使用）
    layer: LayerType = Field(default=LayerType.UNKNOWN)
    warehouse: WarehouseType = Field(default=WarehouseType.UNKNOWN)


# ---------------------------------------------------------------------------
# Job model
# ---------------------------------------------------------------------------

class JobFacets(BaseModel):
    sql: Optional[str] = Field(default=None, description="原始 SQL 语句")
    sql_file: Optional[str] = Field(default=None, description="SQL 文件路径")
    # I-2-job: 调度任务级血缘扩展字段
    dag_id: Optional[str] = Field(default=None, description="Airflow DAG ID")
    task_id: Optional[str] = Field(default=None, description="Airflow Task ID")
    scheduled_at: Optional[str] = Field(default=None, description="任务计划执行时间（ISO 8601）")
    executor: Optional[str] = Field(default=None, description="执行引擎：spark / starrocks / python")


class Job(BaseModel):
    """OpenLineage Job"""
    namespace: str = Field(description="项目/环境命名空间")
    name: str = Field(description="任务名称，通常等于目标表名")
    facets: JobFacets = Field(default_factory=JobFacets)


# ---------------------------------------------------------------------------
# Run model
# ---------------------------------------------------------------------------

class Run(BaseModel):
    """OpenLineage Run"""
    runId: str = Field(default_factory=lambda: str(uuid4()))


# ---------------------------------------------------------------------------
# Top-level RunEvent (OpenLineage)
# ---------------------------------------------------------------------------

class LineageRunEvent(BaseModel):
    """
    符合 OpenLineage 规范的血缘事件。

    完整规范：https://openlineage.io/spec/1-0-5/OpenLineage.json
    """
    eventType: EventType = Field(default=EventType.COMPLETE)
    eventTime: str = Field(
        default_factory=lambda: datetime.now(timezone.utc).isoformat()
    )
    run: Run = Field(default_factory=Run)
    job: Job
    inputs: List[Dataset] = Field(default_factory=list)
    outputs: List[Dataset] = Field(default_factory=list)

    # 扩展字段
    producer: str = Field(
        default="https://github.com/your-org/datapilot/lineage_service"
    )
    schemaURL: str = Field(
        default="https://openlineage.io/spec/1-0-5/OpenLineage.json"
    )


# ---------------------------------------------------------------------------
# Batch extraction result (one SQL file may yield multiple events)
# ---------------------------------------------------------------------------

class SqlFileLineageResult(BaseModel):
    """单个 SQL 文件的血缘提取结果"""
    file_path: str
    warehouse_type: WarehouseType
    events: List[LineageRunEvent] = Field(default_factory=list)
    errors: List[str] = Field(default_factory=list)
    raw_sql: Optional[str] = Field(default=None, description="预处理后的 SQL")


class BatchLineageResult(BaseModel):
    """批量 SQL 目录扫描结果"""
    scanned_files: int = 0
    success_files: int = 0
    failed_files: int = 0
    total_events: int = 0
    results: List[SqlFileLineageResult] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# G6 graph data format (for frontend rendering)
# ---------------------------------------------------------------------------

class G6Node(BaseModel):
    id: str
    label: str
    layer: str = "unknown"
    warehouse: str = "unknown"
    node_type: str = "table"  # "table" | "column"
    schema_name: Optional[str] = None
    table_name: Optional[str] = None
    column_name: Optional[str] = None


class G6Edge(BaseModel):
    source: str
    target: str
    label: Optional[str] = None
    edge_type: str = "table"  # "table" | "column"
    transformation: Optional[str] = None


class G6LineageGraph(BaseModel):
    """AntV G6 可直接消费的血缘图数据"""
    nodes: List[G6Node] = Field(default_factory=list)
    edges: List[G6Edge] = Field(default_factory=list)
    target_table: Optional[str] = None


# ---------------------------------------------------------------------------
# Manual Lineage Patch (VI-patch)
# ---------------------------------------------------------------------------

class ManualLineagePatch(BaseModel):
    """
    管理员手动配置的表级血缘补丁。
    用于补录 Python 脚本、DataX、Flink 等无 SQL 血缘的数据流向。
    """
    id: str = Field(default_factory=lambda: str(uuid4()))
    source_table: str = Field(description="上游表，如 ods.ods_user_raw")
    target_table: str = Field(description="下游表，如 dwd.dwd_user_clean")
    description: str = Field(default="", description="说明，如 'DataX ETL 每日 02:00 全量抽取'")
    tool: str = Field(default="manual", description="来源工具：manual / datax / python / flink")
    created_by: str = Field(default="admin")
    created_at: str = Field(
        default_factory=lambda: datetime.now(timezone.utc).isoformat()
    )
    active: bool = Field(default=True, description="是否启用此补丁")
