# 数仓智能血缘分析系统 — 开发文档

## 1. 环境要求

| 项目 | 要求 |
|------|------|
| Python | 3.10+（推荐 3.13） |
| Node.js | 18+，npm 9+ |
| 系统 | macOS / Linux（Windows 需自行验证路径与脚本） |

---

## 2. 仓库与目录结构

```
db_nl2sql/
├── backend/                 # 后端 FastAPI
│   ├── main.py               # 应用入口、路由挂载、健康检查
│   ├── config.py             # 配置（.env）
│   ├── api/                  # 路由
│   │   ├── chat.py           # POST /api/chat/stream (SSE)
│   │   ├── sessions.py       # /api/sessions CRUD + messages
│   │   └── lineage.py        # 血缘、训练、patches、neighbors
│   ├── agent/                # 对话编排
│   │   ├── orchestrator.py   # 意图分类、NL2SQL/血缘/聊天流程、SSE 发送
│   │   └── prompts.py        # 各类 prompt 文案
│   ├── db/                   # 数据访问
│   │   ├── session_store.py  # SQLite：sessions, messages, lineage_patches
│   │   └── starrocks.py      # StarRocks 连接与只读执行、DDL 拉取
│   ├── services/             # 业务服务
│   │   ├── vanna_service.py  # Vanna + ChromaDB 训练与生成 SQL
│   │   ├── lineage_service.py# 血缘解析、G6 转换、缓存、patches
│   │   ├── chart_service.py  # ECharts option 生成
│   │   ├── sql_safety.py     # 只读校验、LIMIT 注入
│   │   └── openlineage_service.py  # Marquez 上报（可选）
│   ├── models/               # Pydantic 模型
│   │   ├── session.py        # Session, Message, 请求/响应 DTO
│   │   ├── sse_event.py      # SSE 事件类型与 data 模型
│   │   └── lineage.py        # OpenLineage / G6 模型、ManualLineagePatch
│   ├── data/                 # 运行时数据（可 gitignore 部分）
│   │   ├── sessions.db       # SQLite 库文件
│   │   ├── chroma/           # ChromaDB 向量库
│   │   └── *.json, *.yaml    # 示例配置（glossary、patches、udf_mappings）
│   ├── tests/                # 后端单测
│   ├── requirements.txt
│   └── .env                  # 本地配置（不提交）
├── frontend/                 # 前端 Vue 3
│   ├── src/
│   │   ├── main.ts, App.vue
│   │   ├── api/index.ts      # axios 封装、sessionApi/trainingApi/lineageApi/healthApi
│   │   ├── composables/useSSE.ts   # 流式对话 fetch + SSE 解析 + 重试
│   │   ├── stores/           # Pinia：sessions, chat
│   │   ├── types/index.ts    # Session, Message, SSE 类型, ChatBubble, Lineage
│   │   └── components/       # layout、chat、viz（ECharts/DataTable/LineageGraph）
│   ├── package.json, vite.config.ts
│   └── .env / .env.production
├── docs/                     # 文档（本文件所在目录）
├── nginx/                    # 可选 Nginx 配置
├── start.sh                  # 后端启动脚本
├── PHASE*_TESTING_GUIDE.md   # 分阶段测试指南
└── DATA_PREPARATION_GUIDE.md # 数据与训练说明
```

---

## 3. 本地开发流程

### 3.1 克隆与依赖

```bash
cd /path/to/db_nl2sql

# 后端
python -m venv .venv
source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r backend/requirements.txt

# 前端
cd frontend && npm install
```

### 3.2 配置

- 复制并编辑 `backend/.env`（可从 `.env.example` 复制）：至少配置 `DASHSCOPE_API_KEY`、`QWEN_MODEL`；若用 NL2SQL 与训练，配置 StarRocks 与 `STARROCKS_DATABASE`。
- 前端如需指定后端地址：在 `frontend/.env.development` 中设置 `VITE_API_BASE=http://localhost:8000`。

### 3.3 启动

```bash
# 终端 1：后端
cd /path/to/db_nl2sql
./start.sh
# 或: uvicorn backend.main:app --reload --host 0.0.0.0 --port 8000

# 终端 2：前端
cd frontend && npm run dev
```

- 后端：http://localhost:8000（API 文档 http://localhost:8000/docs）
- 前端：http://localhost:5173 或 3000（以 Vite 输出为准）

### 3.4 运行测试

```bash
# 后端
cd /path/to/db_nl2sql
pytest backend/tests -v

# 前端（若有）
cd frontend && npm run test
```

---

## 4. 关键实现说明

### 4.1 意图分类与分支（orchestrator）

- 用户消息先经 LLM 做意图分类：`nl2sql` / `lineage` / `chat`。
- `nl2sql`：Vanna 生成 SQL → 只读校验 → StarRocks 执行 → 结果 + 图表 + 血缘 → 持久化消息。
- `lineage`：从消息中抽表名或整句解析 → 调用血缘服务 → 返回 G6 → 发 SSE `lineage_config`。
- `chat`：仅做对话回复，可选落库。

### 4.2 SSE 协议（chat）

- 请求：`POST /api/chat/stream`，Body `{ "session_id": "...", "message": "..." }`。
- 响应：`text/event-stream`；事件名与 data JSON 见 [API_INTEGRATION.md](./API_INTEGRATION.md)。
- 心跳：每 15 秒发送一行 `: heartbeat`，避免云 LB 空闲断开。

### 4.3 只读与安全（sql_safety）

- 执行前解析 SQL，只允许 SELECT、SHOW、WITH（只读）等；禁止 INSERT/UPDATE/DELETE/DDL 等。
- 可配置表/库白名单；可自动为无 LIMIT 的 SELECT 注入 LIMIT。

### 4.4 血缘数据流

- **来源**：① 配置目录下 SQL 文件扫描（Realtime/Batch）；② 单条 SQL 解析 `POST /api/lineage/analyze`；③ SQLite 中手动 patches。
- **合并**：表血缘查询时，目录解析结果 + 启用状态的 patches 合并为 OpenLineage 事件，再转为 G6 nodes/edges。
- **缓存**：目录扫描结果有 TTL 缓存；增删改 patches 后需 invalidate 缓存（接口内已调用）。

### 4.5 Schema 训练（Vanna）

- DDL：从 StarRocks 拉取 `SHOW CREATE TABLE`，写入 Vanna（ChromaDB）。
- 业务词典：术语 + 表 + 说明 + 示例 SQL，调用 `train_documentation` + `train_sql`。
- 一键 auto-ddl：异步任务拉取当前库全部 DDL 并训练，状态通过 `GET /api/lineage/training/status` 的 `auto_ddl` 返回。

---

## 5. 配置项速查（config.py）

| 变量 | 说明 | 默认示例 |
|------|------|----------|
| dashscope_api_key, qwen_model, qwen_base_url | 阿里云百炼 | - |
| starrocks_host, starrocks_port, starrocks_user, starrocks_password, starrocks_database | StarRocks 连接 | - |
| session_db_path | SQLite 会话库路径 | backend/data/sessions.db |
| chroma_db_path, chroma_collection | ChromaDB 路径与集合名 | data/chroma, starrocks_ddl |
| bigdata_realtime_dir, bigdata_batch_dir | 血缘 SQL 扫描目录 | - |
| cors_origins | CORS 允许的前端源 | localhost:5173, 3000 |
| openlineage_enabled, openlineage_url | 是否上报 Marquez | false |

---

## 6. 文档与测试

- **架构与需求**：见 [ARCHITECTURE.md](./ARCHITECTURE.md)、[REQUIREMENTS.md](./REQUIREMENTS.md)。
- **前后端接口**：见 [API_INTEGRATION.md](./API_INTEGRATION.md)。
- **数据与训练**：见根目录 `DATA_PREPARATION_GUIDE.md`、`docs/DATA_AND_TRAINING.md`。
- **分阶段验收**：见 `PHASE1_TESTING_GUIDE.md`～`PHASE4_TESTING_GUIDE.md`。
