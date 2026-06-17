# 数仓智能血缘分析系统 — 架构设计文档

## 1. 系统概述

本系统是一个**数仓智能血缘分析 + NL2SQL 对话**的一体化平台：支持自然语言转 SQL（基于 Vanna + 大模型）、SQL/目录血缘解析与 G6 图谱展示、会话管理与 Schema 训练，面向数仓分析师与运维人员。

---

## 2. 整体架构

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              用户浏览器 (Vue 3 SPA)                            │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────────────────┐   │
│  │ 会话列表     │  │ 聊天区      │  │ 可视化面板 (图表/数据表/血缘/SQL)     │   │
│  │ LeftPanel   │  │ MiddlePanel │  │ RightPanel (ECharts/DataTable/G6)   │   │
│  └─────────────┘  └─────────────┘  └─────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
                                        │
                    axios (REST)         │         fetch (SSE)
                    /api/sessions       │         /api/chat/stream
                    /api/lineage/*      │
                    /health             │
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                          FastAPI 后端 (backend/)                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐ │
│  │ api/chat     │  │ api/sessions │  │ api/lineage  │  │ 健康检查 /        │ │
│  │ SSE 流式对话  │  │ 会话 CRUD    │  │ 血缘/训练/   │  │ GET /, /health*   │ │
│  └──────┬───────┘  └──────┬───────┘  │ 补丁/邻居    │  └──────────────────┘ │
│         │                 │          └──────┬───────┘                       │
│         ▼                 ▼                 ▼                                │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐ │
│  │ agent/       │  │ db/          │  │ services/    │  │ models/          │ │
│  │ orchestrator │  │ session_     │  │ vanna_       │  │ session, lineage,│ │
│  │ prompts      │  │ store        │  │ lineage_     │  │ sse_event        │ │
│  │              │  │ starrocks    │  │ chart_, sql_ │  │                  │ │
│  │              │  │              │  │ safety       │  │                  │ │
│  └──────────────┘  └──────────────┘  └──────────────┘  └──────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
         │                    │                    │
         ▼                    ▼                    ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐    ┌──────────────────┐
│ 阿里云百炼    │    │ SQLite       │    │ StarRocks    │    │ ChromaDB         │
│ (Qwen)       │    │ sessions.db  │    │ (只读查询 +  │    │ (Vanna 知识库)   │
│ LLM 推理     │    │ 会话/消息/   │    │ DDL 拉取)    │    │ DDL/文档/示例SQL │
│              │    │ lineage_     │    │              │    │                  │
│              │    │ patches      │    │              │    │                  │
└──────────────┘    └──────────────┘    └──────────────┘    └──────────────────┘
                                                                    │
                         ┌─────────────────────────────────────────┘
                         ▼
                ┌──────────────────┐
                │ 本地 SQL 目录     │
                │ Realtime/Batch   │
                │ (血缘扫描)        │
                └──────────────────┘
```

---

## 3. 技术栈

| 层级 | 技术选型 | 说明 |
|------|----------|------|
| 前端 | Vue 3 + TypeScript + Vite | SPA，Pinia 状态，Axios + fetch(SSE) |
| 后端 | FastAPI + Uvicorn | 异步 API，CORS 已配置 |
| 对话/NL2SQL | Vanna + 阿里云百炼 (Qwen) | RAG：ChromaDB 存 DDL/文档/示例 SQL |
| 会话存储 | SQLite (aiosqlite) | sessions / messages / lineage_patches |
| 数仓查询 | StarRocks (MySQL 协议) | 只读连接池，执行生成 SQL、拉取 DDL |
| 向量库 | ChromaDB | Vanna 默认存储，单 collection |
| 血缘解析 | SQLGlot + OpenLineage 模型 | 目录扫描 + 单 SQL 解析 → G6 图 |
| 可视化 | ECharts + AntV G6 | 图表、数据表、血缘图 |

---

## 4. 模块说明

### 4.1 后端 (backend/)

| 模块 | 路径 | 职责 |
|------|------|------|
| 应用入口 | `main.py` | FastAPI 创建、CORS、lifespan（SessionStore/Vanna 初始化）、挂载 chat/sessions/lineage 路由，健康检查 |
| 对话 API | `api/chat.py` | `POST /api/chat/stream` SSE 流，心跳 15s，校验 session 存在后交给 orchestrator |
| 会话 API | `api/sessions.py` | 会话 CRUD、消息列表；全部走 SessionStore |
| 血缘 API | `api/lineage.py` | 表血缘、SQL 解析、目录 scan、训练状态/DDL/glossary/auto-ddl、patches CRUD、邻居懒加载 |
| 编排器 | `agent/orchestrator.py` | 意图分类 → nl2sql/lineage/chat 分支，调用 Vanna/StarRocks/Lineage，发送 SSE 事件，落库消息 |
| 提示词 | `agent/prompts.py` | 意图分类、NL2SQL、血缘、摘要等 system/user prompt |
| 会话库 | `db/session_store.py` | SQLite 异步 CRUD：sessions、messages、lineage_patches |
| 数仓库 | `db/starrocks.py` | 连接池、只读执行、get_create_table_ddl、get_all_ddls |
| Vanna 服务 | `services/vanna_service.py` | ChromaDB 初始化、train_ddl/documentation/sql、generate_sql、get_training_data_count |
| 血缘服务 | `services/lineage_service.py` | SQL/目录解析、OpenLineage 事件、G6 转换、缓存、patches 转事件 |
| 图表服务 | `services/chart_service.py` | 根据 chart_type 生成 ECharts option |
| SQL 安全 | `services/sql_safety.py` | 只读校验、白名单、自动 LIMIT |
| 配置 | `config.py` | pydantic-settings，.env：Qwen、StarRocks、SQLite、Chroma、目录、CORS 等 |

### 4.2 前端 (frontend/)

| 模块 | 路径 | 职责 |
|------|------|------|
| 入口 | `src/main.ts`, `App.vue` | 挂载应用、布局、全局样式 |
| API 客户端 | `src/api/index.ts` | axios 实例、sessionApi / trainingApi / lineageApi / healthApi |
| SSE 对话 | `src/composables/useSSE.ts` | fetch POST `/api/chat/stream`，ReadableStream 解析 SSE，重试与超时，更新 ChatBubble |
| 状态 | `src/stores/sessions.ts`, `chat.ts` | Pinia：会话列表与当前会话、聊天气泡与流式状态 |
| 类型 | `src/types/index.ts` | Session、Message、SSE 事件类型与 payload、ChatBubble、Lineage 图结构 |
| 布局 | `src/components/layout/` | LeftPanel（会话列表+训练按钮）、MiddlePanel（聊天）、RightPanel（Tab：图表/数据/血缘/SQL） |
| 聊天 | `src/components/chat/` | 消息列表、输入框、示例问题、流式展示 |
| 可视化 | `src/components/viz/` | EChartsPanel、DataTable、LineageGraph（G6）、SQL 展示 |

---

## 5. 数据流摘要

- **NL2SQL**：用户输入 → 意图识别为 nl2sql → Vanna 生成 SQL → 只读校验 → StarRocks 执行 → 结果 + 图表/血缘 → 以 SSE 事件推前端；消息与结果写入 SQLite。
- **血缘**：目录/SQL 文件 → lineage_service 解析 → OpenLineage 事件 → G6(nodes/edges)；手动补丁存 SQLite，查询时与解析结果合并。
- **Schema 训练**：StarRocks 拉取 DDL / 业务词典(glossary) → Vanna 写入 ChromaDB；auto-ddl 异步，前端轮询 `/api/lineage/training/status`。

---

## 6. 部署与运行

- **开发**：后端 `uvicorn backend.main:app --reload --host 0.0.0.0 --port 8000`（或 `./start.sh`），前端 `npm run dev`（默认 3000）。
- **前端联调**：`VITE_API_BASE=http://localhost:8000`，后端 CORS 允许 5173/3000。
- **生产**：可前置 Nginx（见 `nginx/`），反向代理后端并托管前端静态资源；SSE 需关闭缓冲（`X-Accel-Buffering: no`）。

---

## 7. 安全与约束

- StarRocks 仅只读；所有执行前经 `sql_safety` 校验。
- 敏感配置（API Key、库密码）来自环境变量/`.env`，不入库。
- 前端不直连数据库，所有数据经后端 API 访问。
