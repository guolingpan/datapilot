w# 前后端 API 对接文档

本文档描述前端与后端的接口约定，便于联调与对接。后端 Base URL 默认 `http://localhost:8000`，前端通过环境变量 `VITE_API_BASE` 配置。

---

## 1. 通用说明

- **Content-Type**：请求体为 JSON 时使用 `Content-Type: application/json`。
- **错误响应**：HTTP 4xx/5xx，Body 常为 `{ "detail": "..." }` 或字符串；前端需统一处理。
- **跨域**：后端已配置 CORS，允许 `cors_origins` 中的前端源（如 `http://localhost:5173`、`http://localhost:3000`）。

---

## 2. 系统与健康检查

| 方法 | 路径 | 说明 | 响应示例 |
|------|------|------|----------|
| GET | `/` | 应用信息 | `{ "name": "数仓智能血缘分析系统", "version": "1.0.0", "docs": "/docs", "redoc": "/redoc" }` |
| GET | `/health` | 存活检查 | `{ "status": "ok", "version": "1.0.0" }` |
| GET | `/health/db` | StarRocks 连通性 | 200: `{ "status": "ok", ... }`；503: 连接失败 |
| GET | `/health/llm` | LLM（Qwen）连通性 | 200: `{ "status": "ok", "response": "..." }`；503: `{ "status": "error", "message": "..." }` |

---

## 3. 会话管理（/api/sessions）

### 3.1 列表会话

- **请求**：`GET /api/sessions?limit=50&offset=0`
- **响应**：`200 OK`

```json
{
  "sessions": [
    {
      "id": "uuid",
      "title": "新对话",
      "created_at": "2025-03-03T12:00:00",
      "updated_at": "2025-03-03T12:00:00",
      "message_count": 0
    }
  ],
  "total": 1
}
```

前端使用：`sessionApi.list()` 返回 `r.data`，需同时使用 `sessions` 与 `total`（当前前端类型可补充 `total`）。

### 3.2 创建会话

- **请求**：`POST /api/sessions`  
  Body: `{ "title": "新对话" }`（可选，默认「新对话」）
- **响应**：`201 Created`

```json
{
  "id": "uuid",
  "title": "新对话",
  "created_at": "2025-03-03T12:00:00",
  "updated_at": "2025-03-03T12:00:00",
  "message_count": 0
}
```

### 3.3 获取单个会话

- **请求**：`GET /api/sessions/{session_id}`
- **响应**：`200 OK` 同上单条 Session；`404` 未找到。

### 3.4 重命名会话

- **请求**：`PATCH /api/sessions/{session_id}`  
  Body: `{ "title": "新标题" }`
- **响应**：`200 OK`，返回更新后的 Session 对象。

### 3.5 删除会话

- **请求**：`DELETE /api/sessions/{session_id}`
- **响应**：`204 No Content`；`404` 未找到。

### 3.6 获取会话消息列表

- **请求**：`GET /api/sessions/{session_id}/messages?limit=100&offset=0`
- **响应**：`200 OK`

```json
{
  "messages": [
    {
      "id": "uuid",
      "session_id": "uuid",
      "role": "user",
      "content": "查询日活",
      "sql": null,
      "chart_type": null,
      "created_at": "2025-03-03T12:00:00"
    }
  ],
  "total": 1
}
```

后端 Message 模型中含 `query_result_summary` 等字段，存储层若落库可能仅有部分字段，以实际返回为准。

---

## 4. 对话流式接口（SSE）

### 4.1 请求

- **方法/URL**：`POST /api/chat/stream`
- **Headers**：`Content-Type: application/json`
- **Body**：

```json
{
  "session_id": "uuid",
  "message": "用户输入的自然语言"
}
```

- **响应**：`200 OK`，`Content-Type: text/event-stream`。  
  连接期间每约 15 秒会发送一行注释 `: heartbeat`，用于保活。

### 4.2 SSE 事件类型与 data 结构

每条事件格式：`event: <type>\ndata: <JSON>\n\n`。前端根据 `event` 解析 `data`。

| event | 说明 | data 示例（字段） |
|-------|------|-------------------|
| `thinking` | 思考过程（流式） | `{ "text": "..." }` |
| `sql_generated` | 生成 SQL | `{ "sql": "SELECT ...", "dialect": "starrocks" }` |
| `query_result` | 查询结果 | `{ "columns": ["col1","col2"], "rows": [[...]], "total": N, "truncated": false }` |
| `chart_config` | 图表配置 | `{ "chart_type": "bar", "option": { /* ECharts option */ } }` |
| `lineage_config` | 血缘图数据 | `{ "nodes": [...], "edges": [...], "target_table": "..." }` |
| `error` | 错误 | `{ "message": "错误信息", "code": null }` |
| `done` | 流结束 | `{ "intent": "nl2sql" }` |

- **nodes 项**：`{ "id", "label", "node_type?", "layer?", "warehouse?", "schema_name?", "table_name?", "column_name?" }`
- **edges 项**：`{ "source", "target", "label?" }`

前端 `useSSE.ts` 中通过 `applyEvent` 根据上述事件更新 `ChatBubble`（thinking、sql、queryResult、chartOption、lineage、error、done）。

### 4.3 错误与 404

- 若 `session_id` 不存在，接口返回 **HTTP 404**，Body 为 `{ "detail": "Session xxx not found" }`，不会走 SSE 流。前端在发起请求后若 `response.ok === false`，应按普通 HTTP 错误处理。

---

## 5. 血缘接口（/api/lineage）

### 5.1 单表血缘图（目录 + 补丁）

- **请求**：`GET /api/lineage/table/{table_name}?depth=3`
- **响应**：`200 OK` — G6 图；`404` 无该表血缘。

```json
{
  "nodes": [ { "id": "...", "label": "...", "layer": "...", "warehouse": "...", "node_type": "table", ... } ],
  "edges": [ { "source": "id1", "target": "id2", "label": null } ],
  "target_table": "ads.xxx"
}
```

### 5.2 SQL 解析血缘

- **请求**：`POST /api/lineage/analyze`  
  Body:

```json
{
  "sql": "SELECT ...",
  "dialect": "starrocks",
  "enable_column_lineage": true,
  "dag_id": null,
  "task_id": null,
  "executor": null
}
```

- **响应**：`200 OK` 同上 G6 结构；`422` 解析失败或无血缘。

### 5.3 目录扫描

- **请求**：`GET /api/lineage/scan?force=false`
- **响应**：`200 OK`

```json
{
  "status": "ok",
  "stats": {
    "realtime": { "total_files": 0, "success_files": 0, "failed_files": 0, "total_events": 0 },
    "batch": { ... }
  },
  "from_cache": true
}
```

### 5.4 邻居懒加载（前端主要用）

- **请求**：`GET /api/lineage/neighbors/{table_name}?depth=1&direction=both`  
  `direction`：`upstream` | `downstream` | `both`
- **响应**：`200 OK` — 同上 G6 结构（nodes/edges/target_table）。

### 5.5 训练状态（轮询）

- **请求**：`GET /api/lineage/training/status`
- **响应**：`200 OK`

```json
{
  "status": "ok",
  "training_data": { "ddl": 10, "documentation": 5, "sql": 3 },
  "auto_ddl": {
    "running": false,
    "result": { "message": "...", "tables_found": ["t1","t2"], "training_data": { ... } },
    "error": null
  }
}
```

前端在调用「一键训练」后轮询此接口，直到 `auto_ddl.running === false`，再根据 `result` 或 `error` 展示结果。

### 5.6 一键自动 DDL 训练

- **请求**：`POST /api/lineage/training/auto-ddl`，无 Body。
- **响应**：`200 OK`

```json
{
  "status": "started",
  "message": "训练已启动，请稍后查看状态。",
  "auto_ddl": { "running": true, "result": null, "error": null }
}
```

若任务已在运行，同样返回 `running: true`，前端继续轮询 status 即可。

### 5.7 手动 DDL 训练（指定表）

- **请求**：`POST /api/lineage/training/ddl`  
  Body: `{ "tables": ["db.t1", "db.t2"], "documentation": null }`（tables 为空或省略表示全库）
- **响应**：`200 OK`，后台执行，返回 `{ "status": "training_started", "message": "..." }`。

### 5.8 业务词典训练

- **请求**：`POST /api/lineage/training/glossary`  
  Body:

```json
{
  "entries": [
    {
      "term": "日活",
      "table": "dwm.dwm_user_active_1d",
      "description": "日活跃用户数宽表，dt 为分区字段...",
      "sample_sql": "SELECT dt, bitmap_count(dau) AS dau FROM dwm.dwm_user_active_1d WHERE ..."
    }
  ]
}
```

- **响应**：`200 OK`  
  `{ "status": "ok", "message": "成功训练 N 条业务文档，M 条示例 SQL。", "training_data": { ... } }`

### 5.9 手动血缘补丁

| 方法 | 路径 | 请求 | 响应 |
|------|------|------|------|
| GET | `/api/lineage/patches?active_only=false` | - | `{ "patches": [...], "total": N }` |
| POST | `/api/lineage/patches` | `{ "source_table", "target_table", "description?", "tool?", "created_by?" }` | `{ "status": "created", "patch": {...} }` |
| DELETE | `/api/lineage/patches/{patch_id}` | - | `{ "status": "deleted", "id": "..." }`；404 未找到 |
| PATCH | `/api/lineage/patches/{patch_id}?active=true` | - | `{ "status": "updated", "id": "...", "active": true }`；404 未找到 |

补丁对象含：`id`, `source_table`, `target_table`, `description`, `tool`, `created_by`, `created_at`, `active`。

---

## 6. 前端调用与类型对应

- **会话**：`sessionApi.list()` → 返回含 `sessions`、`total`；`sessionApi.create(title?)`、`sessionApi.rename(id, title)`、`sessionApi.remove(id)`、`sessionApi.messages(id)` 与上表一致。
- **训练**：`trainingApi.autoDDL()` → POST auto-ddl；`trainingApi.status()` → GET status，用于轮询。
- **血缘**：`lineageApi.neighbors(tableName, depth, direction)` → GET neighbors；`lineageApi.listPatches(activeOnly)`、`lineageApi.createPatch(patch)`、`lineageApi.deletePatch(id)`、`lineageApi.togglePatch(id, active)`。
- **健康**：`healthApi.check()` → GET /health。
- **对话流**：`useSSE.ts` 内使用 `fetch(POST /api/chat/stream, { body: JSON.stringify({ session_id, message }) })`，通过 ReadableStream 解析 SSE 并更新 Pinia/气泡状态。

前端类型定义见 `frontend/src/types/index.ts`（Session、Message、SSE 事件与 ChatBubble、LineageNode/LineageEdge）；接口封装与上述后端路径、Body、Query 保持一致即可。

---

## 7. 小结

| 分类 | 协议 | 说明 |
|------|------|------|
| 会话 | REST | GET/POST/PATCH/DELETE /api/sessions、GET messages |
| 对话 | SSE | POST /api/chat/stream，事件 thinking / sql_generated / query_result / chart_config / lineage_config / error / done |
| 血缘 | REST | table、analyze、scan、neighbors、training/status、training/auto-ddl、training/ddl、training/glossary、patches CRUD |
| 系统 | REST | /、/health、/health/db、/health/llm |

对接时以本文档与后端 `main.py`、`api/*.py`、`models/*.py` 为准；若后端字段有扩展，前端类型与展示做相应补充即可。
