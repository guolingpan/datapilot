"""
Global configuration — reads from .env file via pydantic-settings.
"""
from __future__ import annotations

import os
from functools import lru_cache
from typing import Any
from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=os.path.join(os.path.dirname(__file__), ".env"),
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    # ── LLM（OpenAI 兼容接口，支持 Qwen / Gemini / DeepSeek 等）────────────
    llm_api_key: str = ""
    llm_model: str = "qwen-plus"
    llm_expert_model: str = ""        # 专家模式模型；留空则与 llm_model 相同
    llm_intent_model: str = ""        # intent 分类专用模型；留空则与 llm_model 相同
    llm_base_url: str = "https://dashscope.aliyuncs.com/compatible-mode/v1"
    llm_temperature: float = 0.1      # 低温度保证 SQL 生成稳定性
    llm_timeout: int = 120            # 单次 LLM API 调用超时（秒），可通过 .env 覆盖
    llm_stream_total_timeout: int = 180  # 整体 chat_stream 最长允许时间（秒）

    # Expert Mode：DeepAgents 只负责规划，企业聚合结果不发送给外部 LLM。
    expert_max_steps: int = 12
    expert_max_tool_calls: int = 10
    expert_timeout_seconds: float = 90
    expert_max_replans: int = 2

    # ── StarRocks ──────────────────────────────────────────────────────────
    starrocks_host: str = "localhost"
    starrocks_port: int = 9030
    starrocks_user: str = "root"
    starrocks_password: str = ""
    starrocks_database: str = "dwm"            # 默认连接库（用于 NL2SQL）
    starrocks_connect_timeout: int = 10
    starrocks_query_timeout: int = 60          # seconds
    starrocks_query_mem_limit_mb: int = 2048   # MB；防止大查询打爆 StarRocks 内存
    starrocks_offline_mode: bool = False       # 离线模式：不连接 StarRocks，仅从文件加载 DDL
    starrocks_pool_size: int = 10              # 连接池大小
    starrocks_pool_workers: int = 4            # 线程池 workers 数（异步执行器）

    # 血缘分析时需要扫描的库（留空则扫描所有库）
    starrocks_lineage_databases: list[str] = []  # 例如: ["ods", "dwd", "dwm", "dws", "ads", "dim"]

    # ── 会话存储 (SQLite / MySQL) ──────────────────────────────────────────
    # 默认用 SQLite，如需 MySQL 请设置 mysql_host != "sqlite"
    session_db_path: str = os.path.join(os.path.dirname(__file__), "data", "sessions.db")
    context_window_turns: int = 10     # 保留最近 N 轮对话作为上下文（Token 模式下为候选池大小）
    context_max_tokens: int = 4000    # 上下文 Token 预算（chars/4 估算）

    # MySQL 配置（设置 mysql_host 为实际主机名时自动启用）
    mysql_host: str = "sqlite"         # "sqlite" = 使用 SQLite；否则连接 MySQL
    mysql_port: int = 3306
    mysql_user: str = "root"
    mysql_password: str = ""
    mysql_database: str = "nl2sql"
    mysql_pool_size: int = 20          # 连接池大小

    # Redis 缓存配置
    redis_host: str = "localhost"
    redis_port: int = 6379
    redis_password: str = ""
    redis_db: int = 0
    redis_ttl_ddl: int = 3600          # DDL 缓存 1 小时
    redis_ttl_context: int = 1800      # 会话上下文缓存 30 分钟
    redis_max_connections: int = 50    # Redis 连接池上限

    # ── Vanna / ChromaDB ───────────────────────────────────────────────────
    chroma_db_path: str = os.path.join(os.path.dirname(__file__), "data", "chroma")
    chroma_collection: str = "starrocks_ddl"

    # ── Agent 记忆系统 / Qdrant ─────────────────────────────────────────────
    qdrant_mode: str = "local"  # "local" 或 "server"
    qdrant_local_path: str = os.path.join(os.path.dirname(__file__), "data", "qdrant")  # local 模式下的数据路径
    qdrant_host: str = "localhost"  # server 模式下的主机
    qdrant_port: int = 6333  # server 模式下的端口
    qdrant_collection: str = "user_memories"
    qdrant_vector_size: int = 1536  # text-embedding-3-small
    qdrant_distance: str = "Cosine"

    # ── SQL 血缘数据目录 ────────────────────────────────────────────────────
    bigdata_realtime_dir: str = os.path.join(os.path.dirname(__file__), "..", "data", "sql", "realtime")
    bigdata_batch_dir: str = os.path.join(os.path.dirname(__file__), "..", "data", "sql", "batch")
    bigdata_realtime_python_dir: str = ""
    bigdata_batch_python_dir: str = ""
    bigdata_flink_dir: str = ""

    # ── Neo4j 血缘图谱 ─────────────────────────────────────────────────────
    neo4j_uri: str = "bolt://localhost:7687"
    neo4j_user: str = "neo4j"
    neo4j_password: str = ""

    # ── CORS ────────────────────────────────────────────────────────────────
    cors_origins: list[str] = ["http://localhost:5173", "http://localhost:3000", "http://localhost:5174"]

    # ── Cookie 安全 ──────────────────────────────────────────────────────────
    cookie_secure: bool = False        # 生产环境（HTTPS）设为 True

    # ── OpenLineage / Marquez 集成（可选）────────────────────────────────────
    # 设为 true 后每次成功执行 SQL 时向 Marquez 上报 RunEvent
    openlineage_enabled: bool = False
    openlineage_url: str = "http://localhost:5000"   # Marquez API base URL
    openlineage_namespace: str = "nl2sql"            # 逻辑命名空间
    openlineage_timeout: float = 5.0                 # 上报超时（秒）

    # ── 环境 ────────────────────────────────────────────────────────────────
    debug: bool = False
    app_title: str = "数仓助手"
    app_version: str = "1.0.0"
    app_workers: int = 4               # uvicorn workers 数（Docker entrypoint 使用）

    # ── 日志 ────────────────────────────────────────────────────────────────
    log_level: str = "INFO"            # DEBUG / INFO / WARNING / ERROR
    log_format: str = "text"           # text（人类可读）| json（生产聚合）

    @field_validator("debug", mode="before")
    @classmethod
    def normalize_debug_mode(cls, value: Any) -> Any:
        """Accept deployment-style DEBUG=release/development values."""
        if isinstance(value, str):
            normalized = value.strip().lower()
            if normalized in {"release", "prod", "production"}:
                return False
            if normalized in {"dev", "develop", "development"}:
                return True
        return value


@lru_cache
def get_settings() -> Settings:
    """单例 Settings，全局共享。"""
    return Settings()
