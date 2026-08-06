"""
Session & Message Pydantic models.
"""
from __future__ import annotations

from datetime import datetime
from typing import Any, Dict, List, Literal, Optional
from uuid import uuid4

from pydantic import BaseModel, Field

SessionMode = Literal["analytics", "ck2sr_modeling", "dw_requirement", "prod_support"]


class Message(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid4()))
    session_id: str
    role: str                          # "user" | "assistant" | "system"
    content: str
    created_at: datetime = Field(default_factory=datetime.now)
    # 可选附加字段，存储 AI 回复中附带的结构化数据
    sql: Optional[str] = None
    query_result_summary: Optional[str] = None
    chart_type: Optional[str] = None


class Session(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid4()))
    title: str = "新对话"
    mode: SessionMode = "analytics"
    user_id: Optional[str] = None  # 用户标识符（浏览器匿名 UUID 或登录 ID）
    expert_id: Optional[str] = None
    expert_context: Optional[Dict[str, Any]] = None
    created_at: datetime = Field(default_factory=datetime.now)
    updated_at: datetime = Field(default_factory=datetime.now)
    message_count: int = 0


# ── Request / Response DTOs ─────────────────────────────────────────────────

class CreateSessionRequest(BaseModel):
    title: str = "新对话"
    mode: SessionMode = "analytics"
    user_id: Optional[str] = None  # 用户标识符
    expert_id: Optional[str] = None
    expert_context: Optional[Dict[str, Any]] = None


class UpdateSessionRequest(BaseModel):
    title: Optional[str] = None
    mode: Optional[SessionMode] = None
    expert_id: Optional[str] = None
    expert_context: Optional[Dict[str, Any]] = None


class ChatRequest(BaseModel):
    session_id: str
    message: str
    mode: Optional[SessionMode] = None
    user_id: Optional[str] = None  # 用户标识符
    expert: bool = False            # True = 专家模式，使用 llm_expert_model
    expert_id: Optional[str] = None
    expert_context: Optional[Dict[str, Any]] = None


class SessionListResponse(BaseModel):
    sessions: List[Session]
    total: int


class MessageListResponse(BaseModel):
    messages: List[Message]
    total: int
