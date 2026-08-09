"""
SSE (Server-Sent Events) event type definitions.

Protocol:  event: <type>\ndata: <json>\n\n
Frontend consumes these events to drive chat UI and visualization panel.
"""
from __future__ import annotations

import json
from enum import Enum
from typing import Any, Dict, List, Optional

from pydantic import BaseModel, Field

from backend.core.sql_dialect import EXECUTION_DIALECT


class SSEEventType(str, Enum):
    THINKING   = "thinking"        # Agent 思考过程（流式文本）
    SQL        = "sql_generated"   # 生成的 SQL 语句
    RESULT     = "query_result"    # StarRocks 查询结果
    CHART      = "chart_config"    # ECharts option JSON
    LINEAGE    = "lineage_config"  # G6 血缘图 nodes/edges
    SUMMARY    = "summary"         # 查询结果数据洞察摘要
    EXPERT     = "expert_progress" # 可公开的专家计划 / 工具执行状态
    ERROR      = "error"           # 错误信息
    DONE       = "done"            # 流结束信号


# ── Per-event data schemas ──────────────────────────────────────────────────

class ThinkingData(BaseModel):
    text: str


class SqlGeneratedData(BaseModel):
    sql: str
    dialect: str = EXECUTION_DIALECT
    original_sql: Optional[str] = None   # 有则前端渲染 diff 视图


class QueryResultData(BaseModel):
    columns: List[str]
    rows: List[List[Any]]
    total: int
    truncated: bool = False        # 是否因数量过多被截断


class ChartConfigData(BaseModel):
    chart_type: str                # "bar" | "pie" | "line" | "scatter" | "table"
    option: Dict[str, Any]         # ECharts option 对象


class LineageConfigData(BaseModel):
    nodes: List[Dict[str, Any]]
    edges: List[Dict[str, Any]]
    target_table: Optional[str] = None


class SummaryData(BaseModel):
    text: str              # 自然语言数据洞察摘要


class ExpertProgressData(BaseModel):
    phase: str
    status: str
    message: str
    plan: List[Dict[str, Any]] = Field(default_factory=list)
    tool: Optional[Dict[str, Any]] = None


class ErrorData(BaseModel):
    message: str
    code: Optional[str] = None


class DoneData(BaseModel):
    intent: Optional[str] = None  # 实际触发的意图


# ── SSE 格式化工具 ───────────────────────────────────────────────────────────

def make_sse_message(event_type: SSEEventType, data: Any) -> str:
    """
    格式化为 text/event-stream 规范字符串：
        event: thinking\ndata: {"text":"..."}\n\n
    """
    if isinstance(data, BaseModel):
        payload = data.model_dump()
    elif isinstance(data, dict):
        payload = data
    else:
        payload = {"value": data}

    return f"event: {event_type.value}\ndata: {json.dumps(payload, ensure_ascii=False)}\n\n"
