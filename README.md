# 数仓智能助手 — 技术文档

> 一个面向数据仓库团队的 AI 对话系统，能够将自然语言转换为 StarRocks/Hive SQL，并提供完整的数据血缘图谱分析能力。

---

## 目录

1. [系统定位](#1-系统定位)
2. [整体架构](#2-整体架构)
3. [后端技术栈](#3-后端技术栈)
4. [前端技术栈](#4-前端技术栈)
5. [核心功能与实现](#5-核心功能与实现)
6. [数据流与请求链路](#6-数据流与请求链路)
7. [存储体系](#7-存储体系)
8. [安全体系](#8-安全体系)
9. [部署与配置](#9-部署与配置)
10. [技术亮点](#10-技术亮点)
11. [附录：项目文件结构](#附录项目文件结构)

---

## 1. 系统定位

这是一个面向内部数仓团队的智能辅助工具，覆盖以下核心场景：

| 场景 | 描述 |
|------|------|
| **NL2SQL** | 用中文提问，系统自动生成 StarRocks SQL 并执行，返回数据和洞察摘要 |
| **SQL 转换器** | 在 StarRocks / Hive / Spark / MySQL / PostgreSQL 等方言之间互转，支持语法校验 |
| **血缘图谱** | 可视化展示表与表之间的上下游数据流转关系，支持列级血缘追溯 |
| **知识库管理** | 向量化存储 DDL / SQL 示例 / 业务文档，作为 AI 生成 SQL 的上下文 |
| **指标目录** | 按数仓分层浏览所有指标表，查看每张表的血缘详情和 Markdown 报告 |
| **智能记忆** | 每轮对话后自动提炼用户偏好和业务上下文，注入后续对话 |

---

## 2. 整体架构

```
┌─────────────────────────────────────────────────────────────┐
│                        Browser                               │
│  Vue 3 + Vite + TypeScript + Pinia + TailwindCSS             │
│  ┌──────────┐ ┌──────────┐ ┌──────────────┐ ┌───────────┐  │
│  │ Chat面板  │ │ 血缘图谱  │ │  SQL转换器   │ │ 右侧面板  │  │
│  │ SSE流式  │ │ VueFlow  │ │  sqlglot验证  │ │ 数据表格  │  │
│  └──────────┘ └──────────┘ └──────────────┘ └───────────┘  │
└──────────────────────────┬──────────────────────────────────┘
                           │ HTTP / SSE
┌──────────────────────────▼──────────────────────────────────┐
│                    FastAPI (Python 3.13)                      │
│  uvicorn [standard]  —  ASGI 应用服务器                       │
│                                                               │
│  ┌──────────────┐  ┌──────────────┐  ┌─────────────────┐    │
│  │ Agent Orch.  │  │  Auth API    │  │  Lineage API    │    │
│  │ 意图路由+分发 │  │ JWT + bcrypt │  │  Neo4j + sqlglot│    │
│  └──────┬───────┘  └──────────────┘  └─────────────────┘    │
│         │ 按 intent 分发                                       │
│  ┌──────▼───────────────────────────────────────────────┐    │
│  │                   Skills（技能层）                     │    │
│  │  NL2SQLSkill  │  LineageSkill  │  ChatSkill  │  ...   │    │
│  └──────┬────────────────────────────────────────────────┘    │
│         │                                                      │
│  ┌──────▼──────────┐   ┌─────────────────────────────────┐   │
│  │  Vanna Service  │   │       StarRocks DB               │   │
│  │  ChromaDB RAG   │   │  mysql-connector (MySQL协议)     │   │
│  │  OpenAI-compat  │   │  EXPLAIN 预校验 + 自我纠错        │   │
│  └─────────────────┘   └─────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
         │          │          │           │
    ┌────▼───┐ ┌────▼────┐ ┌──▼─────┐ ┌──▼────┐
    │ MySQL  │ │ChromaDB │ │ Neo4j  │ │ Redis │
    │会话/用户│ │DDL/SQL  │ │ 血缘图  │ │ 缓存  │
    │记忆/补丁│ │文档向量  │ │431节点 │ │       │
    └────────┘ └─────────┘ └────────┘ └───────┘
```

---

## 3. 后端技术栈

### 3.1 运行时

| 组件 | 版本 | 作用 |
|------|------|------|
| **Python** | 3.13 | 运行时语言 |
| **FastAPI** | ≥0.115 | Web 框架，自动生成 OpenAPI 文档 |
| **uvicorn[standard]** | ≥0.30 | ASGI 服务器（含 websockets + httptools） |
| **Gunicorn** | ≥22 | 生产进程管理（多 worker + uvicorn worker） |
| **pydantic v2** | ≥2.0 | 数据验证、序列化、Settings 管理 |
| **pydantic-settings** | ≥2.0 | 从 `.env` 文件读取配置，`lru_cache` 单例 |

### 3.2 AI / NL2SQL 核心

| 组件 | 版本 | 作用 |
|------|------|------|
| **Vanna.ai** | ≥0.7 (legacy API) | Text-to-SQL 框架，RAG 检索 + LLM 生成 |
| **ChromaDB** | ≥0.5 | 向量数据库，存储 DDL/SQL/文档 Embedding |
| **openai** | ≥1.30 | OpenAI 兼容客户端，对接阿里云百炼 Qwen |
| **LangChain** | ≥0.3 | Agent 工具链（可选的 LangGraph runtime） |
| **LangGraph** | ≥0.2 | 状态机式 Agent 编排（实验性 runtime） |

**LLM 接入方式：** 使用阿里云百炼 DashScope 的 OpenAI 兼容接口（`https://dashscope.aliyuncs.com/compatible-mode/v1`），默认模型 `qwen-plus`。只需更换 `.env` 中的 `LLM_API_KEY` / `LLM_BASE_URL` / `LLM_MODEL` 即可切换到任意 OpenAI 兼容模型（DeepSeek / Gemini / Claude 等）。

### 3.3 SQL 解析与血缘

| 组件 | 版本 | 作用 |
|------|------|------|
| **sqlglot** | ≥29 | SQL 解析、方言转换、列级血缘提取、语法校验 |

sqlglot 是整个血缘分析的核心引擎。它能够：
- 将 StarRocks SQL 解析为 AST，遍历 INSERT...SELECT 语句提取 source/target 表
- 通过 `sqlglot.lineage()` API 追溯每个输出字段的上游来源（列级血缘）
- 将 SQL 在不同方言之间转换（TRANSLATE 功能）
- 解析时携带行列号，提供精确的语法错误定位

### 3.4 数据库连接

| 组件 | 用途 |
|------|------|
| **mysql-connector-python** | 连接 StarRocks（StarRocks 完全兼容 MySQL 5.7 协议） |
| **aiomysql + SQLAlchemy[asyncio]** | 异步连接 MySQL，用于会话/用户/记忆/血缘补丁存储 |
| **aiosqlite** | 本地 SQLite fallback（开发环境无 MySQL 时） |
| **neo4j** | 异步 Bolt 驱动，连接血缘图谱数据库 |
| **redis[asyncio]** | DDL 缓存（1h TTL）和会话上下文缓存（30min TTL） |
| **qdrant-client[fastembed]** | 向量数据库，用于 Agent 记忆系统的相似度检索 |

### 3.5 认证与安全

| 组件 | 用途 |
|------|------|
| **python-jose[cryptography]** | JWT 生成与验证（HS256 算法） |
| **bcrypt** | 用户密码哈希（直接调用，绕过 passlib 兼容问题） |
| **hashlib.sha256** | Refresh Token 哈希存储（绕过 bcrypt 72字节截断限制） |
| **python-multipart** | 解析 OAuth2 Form 表单（`OAuth2PasswordRequestForm`） |

### 3.6 定时任务与协议

| 组件 | 用途 |
|------|------|
| **APScheduler** | 每天凌晨 02:00 清理过期记忆（TTL 管理） |
| **sse-starlette** | Server-Sent Events 流式响应（NL2SQL 逐步返回结果） |
| **OpenLineage** | 数据血缘事件上报协议（可选，支持 Marquez） |

---

## 4. 前端技术栈

### 4.1 框架与构建

| 组件 | 版本 | 作用 |
|------|------|------|
| **Vue 3** | ^3.5 | Composition API 组件框架 |
| **TypeScript** | ~5.9 | 全量类型检查，`vue-tsc` 构建时检查 |
| **Vite** | ^7.3 | 极速 HMR 开发服务器，ESM 原生打包 |
| **vue-tsc** | ^3.2 | Vue + TypeScript 联合类型检查 |

### 4.2 状态管理与路由

| 组件 | 版本 | 作用 |
|------|------|------|
| **Pinia** | ^3.0 | 现代化状态管理（替代 Vuex） |
| **vue-router** | ^4.6 | 客户端路由，`/login` → `/` 守卫逻辑 |

**Store 设计：**
- `useAuthStore` — JWT token、用户信息、登录/注销
- `useChatStore` — 对话气泡、SSE 流式状态、右侧面板数据
- `useSessionsStore` — 会话列表、当前会话

### 4.3 UI 与样式

| 组件 | 版本 | 作用 |
|------|------|------|
| **TailwindCSS** | ^3.4 | 原子化 CSS，无 UI 库依赖，全手写组件 |
| **PostCSS + Autoprefixer** | — | CSS 处理管道 |

整个 UI 没有引入 Element Plus / Ant Design 等 UI 库，所有组件（按钮、面板、标签页、滑入动画）均用 Tailwind 原子类手写，保持极轻的依赖体积。

### 4.4 图表与可视化

| 组件 | 版本 | 作用 |
|------|------|------|
| **@vue-flow/core** | ^1.48 | 血缘图谱节点连线图，基于 Vue Flow |
| **@dagrejs/dagre** | ^3.0 | DAG 布局算法，自动计算节点坐标 |
| **@antv/g6** | ^5.0 | AntV G6 图渲染引擎（备用/深度血缘场景） |
| **ECharts + vue-echarts** | ^5.6 | 查询结果数据可视化（柱状图、折线图等） |

### 4.5 Markdown 与语法高亮

| 组件 | 版本 | 作用 |
|------|------|------|
| **marked** | ^17.0 | AI 回复的 Markdown 渲染 |
| **DOMPurify** | ^3.3 | Markdown HTML 输出 XSS 净化 |
| **shiki** | ^4.0 | 代码块语法高亮（SQL / Python / JSON 等） |

### 4.6 HTTP 通信

| 组件 | 版本 | 作用 |
|------|------|------|
| **axios** | ^1.13 | REST API 请求（会话管理、血缘查询等） |
| **fetch API** | 原生 | SSE 流式请求（`/api/chat/stream`），需要流式读取不能用 axios |

---

## 5. 核心功能与实现

### 5.1 NL2SQL 全链路

用户发送中文问题后，系统经历以下 9 个步骤：

```
用户问题
    │
    ▼
① 意图分类（LLM 分类，max_tokens=10，temperature=0）
    │
    ▼  intent = "nl2sql"
② Vanna RAG 检索（ChromaDB 向量搜索 DDL + SQL + DOC）
    │  相关上下文注入 LLM prompt
    ▼
③ SQL 生成（OpenAI-compat API → Qwen）
    │
    ▼
④ 安全检查（只读白名单：SELECT / SHOW / EXPLAIN）
    │
    ▼
⑤ 表存在性检查（StarRocks 查 information_schema）
    │  如有幻觉表名 → 自动拉取真实 DDL → 重新生成（Auto-Heal）
    ▼
⑥ EXPLAIN 预校验（StarRocks EXPLAIN 语法检查）
    │  失败 → LLM 自我纠错（最多 2 次重试）
    ▼
⑦ 执行查询（异步，最大 500 行，内存限制 2048MB）
    │
    ▼
⑧ 数据洞察摘要（LLM 生成 3-5 句中文摘要）
    │
    ▼
⑨ 血缘解析（sqlglot 解析生成的 SQL，提取 source/target 表）
    │
    ▼  后台 asyncio.create_task（不阻塞响应）
⑩ 自我学习（将成功的 question→sql 存回 ChromaDB）
⑪ OpenLineage 上报（可选）
```

**SSE 事件类型：**

| 事件类型 | 数据结构 | 前端行为 |
|----------|----------|---------|
| `thinking` | `{text}` | 显示灰色思考状态文字 |
| `sql` | `{sql, dialect}` | 展示 SQL 代码块，Shiki 高亮 |
| `result` | `{columns, rows, total, truncated}` | 表格展示 + ECharts 图表 |
| `summary` | `{text}` | AI 数据洞察摘要（Markdown） |
| `lineage` | `{nodes, edges, target_table}` | 右侧面板血缘图 |
| `error` | `{message}` | 红色错误提示 |
| `done` | `{intent}` | 结束标志，前端停止 loading |

### 5.2 意图路由系统

```python
# 6 种意图，LLM 分类后路由到对应 Skill
Skills = {
    "nl2sql":      NL2SQLSkill,       # 数据查询 → SQL生成+执行
    "lineage":     LineageSkill,      # 血缘查询 → Neo4j图谱
    "schema":      SchemaSkill,       # 表结构查询 → DDL展示
    "knowledge":   KnowledgeSkill,    # 文档检索 → RAG回答
    "sql_explain": SqlExplainSkill,   # SQL解释 → LLM讲解
    "chat":        ChatSkill,         # 兜底通用对话
}
```

每个 Skill 是独立的 `BaseSkill` 子类，拥有统一接口 `async def handle(...) -> AsyncGenerator[str, None]`，返回 SSE 字符串流。新增功能只需新建 Skill 文件并加入 `ALL_SKILLS` 列表，Orchestrator 无需修改（开闭原则）。

### 5.3 RAG 知识库（Vanna + ChromaDB）

**知识库结构：**

```
ChromaDB（backend/data/chroma/）
├── ddl collection           — 建表语句（当前 255 条）
├── sql collection           — SQL 示例（当前 538 条）
└── documentation collection — 业务文档（当前 349 条）
```

**工作原理：**

1. 用户问题经过 Embedding（OpenAI text-embedding 模型）转为向量
2. 从三个 collection 各自检索 Top-K 最相关内容（默认 DDL 5条，SQL 5条，DOC 3条）
3. 检索结果拼入 LLM system prompt，提供 Schema 上下文
4. LLM 基于真实 DDL 生成准确 SQL（而非靠训练数据猜测表结构）

**自学习：** 每次成功执行的 `(question, sql)` 对会自动存回 SQL collection，下次类似问题直接命中历史示例，准确率持续提升。

**Auto-DDL 训练：** 调用 `POST /api/lineage/training/auto-ddl` 接口，系统会：
1. 连接 StarRocks，执行 `SHOW CREATE TABLE` 拉取所有表的真实 DDL
2. 批量存入 ChromaDB DDL collection
3. 异步执行，前端通过轮询 `/api/lineage/training/status` 获取进度

### 5.4 血缘图谱系统

血缘图谱是整个系统技术深度最高的模块，融合了多项技术：

**数据来源（三层）：**

```
1. sqlglot 静态分析
   ├── 扫描实际 SQL 文件（RealtimeDataWareHouse / batchdatawarehouse）
   ├── 解析 INSERT INTO ... SELECT ... 提取 source→target 关系
   └── 支持 CTE、UNION ALL、多层子查询

2. Neo4j 持久化存储
   ├── 431 个节点（mysql_db / kafka_topic / flink_job / sr_table / sr_view / hive_table）
   ├── 1064 条边（FLOWS_TO 关系）
   └── 全文索引：node_id / name / node_type

3. MySQL 手动补丁（lineage_patches 表）
   └── 人工标注无法静态分析的血缘关系（如 Python ETL、Flink SQL）
```

**列级血缘追溯：**

```python
# 基于 sqlglot.lineage() API
from sqlglot.lineage import lineage

# 例：追溯 ads_sales_daily.total_amount 的来源
node = lineage(
    column="total_amount",
    sql="SELECT SUM(amount) AS total_amount FROM dwd_order_detail",
    dialect="starrocks",
)
# 返回树形结构：total_amount ← SUM(amount) ← dwd_order_detail.amount
```

**前端渲染：** VueFlow（节点图库）+ Dagre（DAG 自动布局）

- 不同类型节点用不同颜色/图标区分（SR表、Hive表、Kafka、Flink等）
- 支持点击节点懒加载下游子图（N 跳邻居）
- 节点详情面板展示字段列表、DDL、业务描述

**OpenLineage 协议：** 每次 SQL 执行成功后，可选向 Marquez 上报标准 OpenLineage RunEvent JSON，实现跨系统血缘互通。

### 5.5 SQL 转换器

独立功能页，支持：

- **方言转换：** StarRocks ↔ Hive ↔ Spark ↔ MySQL ↔ PostgreSQL ↔ ClickHouse ↔ BigQuery，底层调用 `sqlglot.transpile()`
- **语法校验：** `POST /api/learn/validate`，sqlglot 解析报告精确行列号错误
- **Token 复制：** 点击 SQL 中任意字段名/函数名即可复制到剪贴板（正则 `/^[\w$.@#]+$/` 识别 token）
- **函数参考库：** 25 个常用函数 × 7 个分类（聚合/窗口/字符串/日期/条件/类型转换/位图），每个函数包含多方言示例和说明

### 5.6 Agent 记忆系统

```
对话结束后（非阻塞 asyncio.create_task）：
    ↓
MemoryValueChecker（过滤低价值内容，如纯打招呼）
    ↓
MemoryExtractionLLM（LLM 提炼关键事实：用户偏好、业务上下文、SQL 习惯）
    ↓
Qdrant 向量存储（cosine 相似度检索）
    ↓
下次对话时：检索相关记忆 → 注入 system prompt → AI 能记住用户习惯
```

TTL 管理：APScheduler 每天凌晨 02:00 清理过期记忆（重要度低 + 时间超过阈值）。

### 5.7 认证系统（JWT 双 Token）

```
登录流程：
POST /api/auth/login (username + password)
    ↓
bcrypt.verify(password, hashed)
    ↓
生成 Access Token（JWT HS256，15分钟有效）
生成 Refresh Token（随机 86 字节，SHA-256 哈希后存 MySQL）
    ↓
Response: { access_token } + Set-Cookie: refresh_token (httpOnly, 7天)

刷新流程：
POST /api/auth/refresh（携带 httpOnly cookie）
    ↓
SHA-256(cookie_value) 与数据库比对
    ↓
生成新 Access Token，旋转 Refresh Token（旧的作废）
```

**关键设计：** Refresh Token 使用 `hashlib.sha256` 而非 bcrypt 存储，因为 bcrypt 有 72 字节截断限制，86 字节的 token 会被静默截断导致安全漏洞。

---

## 6. 数据流与请求链路

### 6.1 SSE 流式对话完整链路

```
Frontend (fetch + ReadableStream)
    POST /api/chat/stream {session_id, message, mode}
    ↓
Backend (sse-starlette EventSourceResponse)
    AgentOrchestrator.chat_stream()  ← async generator
    ├── 保存用户消息到 MySQL/SQLite
    ├── 加载最近 10 轮上下文（context window）
    ├── LLM 意图分类（同步调用，run_in_executor）
    ├── 路由到对应 Skill
    │   └── Skill.handle()  ← async generator，yield SSE 字符串
    ├── 保存 AI 回复到 MySQL/SQLite
    └── 后台：记忆提炼（asyncio.create_task，不阻塞响应）

Frontend SSE 解析：
    每收到一行 "data: {...}" → JSON.parse → 按 type 更新 bubble 状态
    ├── thinking → 更新 thinkingText
    ├── sql      → 设置 bubble.sql，触发 Shiki 高亮
    ├── result   → 设置 bubble.queryResult，渲染表格
    ├── summary  → 追加到 bubble.content
    ├── lineage  → 更新 latestLineage，右侧面板渲染血缘图
    └── done     → isStreaming = false，停止 loading
```

### 6.2 断线重连策略

SSE 连接支持指数退避重连：

```
首次失败 → 等待 2s → 重试
再次失败 → 等待 4s → 重试
再次失败 → 等待 8s → 放弃（最多 3 次）
总超时：120s（超时后中止并提示）
```

每次重连前重置 bubble 状态，避免内容累积重复。

### 6.3 血缘图懒加载

血缘图采用懒加载设计，避免一次性加载 431 个节点卡死浏览器：

```
1. 用户搜索表名 → GET /api/lineage/graph/search
2. 点击节点      → GET /api/lineage/graph/{nodeId}?depth=6
                   （Neo4j Cypher: N 跳 BFS，返回子图）
3. 点击展开下游  → GET /api/lineage/graph-downstream/{nodeId}
                   （仅加载直接下游 1 跳）
```

---

## 7. 存储体系

### 7.1 存储职责划分

| 存储 | 技术 | 存储内容 | 特点 |
|------|------|---------|------|
| **ChromaDB** | 本地文件 | DDL/SQL/文档向量 | RAG 检索，Embedding 相似度搜索 |
| **Neo4j** | 图数据库 | 血缘节点和边 | Cypher 查询，天然支持图遍历 |
| **MySQL** | 关系型 | 用户/会话/记忆/补丁 | ACID 事务，主数据存储 |
| **SQLite** | 本地文件 | 会话（开发 fallback） | 无需安装，开箱即用 |
| **Redis** | 内存 | DDL 缓存/上下文缓存 | 降低 StarRocks 查询频率 |
| **Qdrant** | 向量数据库 | 用户记忆向量 | 记忆相似度检索 |

### 7.2 MySQL 表结构

```sql
sessions           -- 对话会话（id, title, mode, user_id）
messages           -- 对话消息（id, session_id, role, content）
users              -- 用户账号（id, username, password_hash, role）
user_sessions      -- Refresh Token（user_id, token_hash, expires_at）
lineage_patches    -- 手动血缘补丁（source_table, target_table, active）
user_memories      -- 提炼的用户记忆（user_id, content, importance, ttl）
```

### 7.3 Neo4j 数据模型

```cypher
(:LineageNode {
    id: "sr:dwm.ads_sales_daily",    // 全局唯一 ID（前缀区分类型）
    node_type: "sr_table",           // mysql_db / kafka_topic / flink_job
                                     // sr_table / sr_view / hive_table
    name: "ads_sales_daily",
    layer: "ADS",                    // ODS / DWD / DWS / ADS / DIM
    description: "...",
    meta_json: "{...}"               // 额外元数据（JSON 字符串）
})-[:FLOWS_TO {
    edge_type: "transform",
    label: "dwd→ads"
}]->(:LineageNode)
```

---

## 8. 安全体系

### 8.1 SQL 注入防护

NL2SQL 生成的 SQL 经过多重安全过滤：

1. **只读白名单：** `is_readonly_sql()` 函数，基于 sqlglot AST 检查，仅允许 SELECT/SHOW/EXPLAIN
2. **LIMIT 注入：** `inject_limit_if_missing()` 自动为无 LIMIT 的查询加上 `LIMIT 500`
3. **内存限制：** StarRocks 查询设置 `query_mem_limit = 2048MB`，防止大查询打爆集群
4. **EXPLAIN 预校验：** 执行前先用 EXPLAIN 验证，检测笛卡尔积并阻断

### 8.2 XSS 防护

所有 AI 生成的 Markdown 内容，渲染为 HTML 前经过 DOMPurify 净化：

```typescript
import DOMPurify from 'dompurify'
import { marked } from 'marked'

const html = DOMPurify.sanitize(marked.parse(aiResponse))
```

### 8.3 CORS 配置

生产环境需在 `.env` 中明确列出允许的 origin，默认仅允许 localhost 开发端口：

```
CORS_ORIGINS=["http://localhost:5173", "http://localhost:3000"]
```

### 8.4 路由鉴权

- 前端路由守卫：所有非 `/login` 路由要求已登录（`useAuthStore().isLoggedIn`）
- 后端 API 通过 `Depends(get_current_user)` 依赖注入验证 JWT
- Refresh Token 存储在 httpOnly cookie，不可被 JavaScript 读取，防止 XSS 盗取

---

## 9. 部署与配置

### 9.1 关键配置项（`.env`）

```bash
# LLM（必填）
LLM_API_KEY=sk-xxxx
LLM_MODEL=qwen-plus
LLM_BASE_URL=https://dashscope.aliyuncs.com/compatible-mode/v1

# StarRocks（可设置离线模式开发）
STARROCKS_HOST=your-starrocks-host
STARROCKS_DATABASE=dwm
STARROCKS_OFFLINE_MODE=false     # true = 不连接SR，仅做语法检查

# MySQL（用于会话/用户/记忆）
MYSQL_HOST=your-mysql-host
MYSQL_DATABASE=nl2sql
MYSQL_PASSWORD=xxxx

# Neo4j（血缘图谱）
NEO4J_URI=bolt://localhost:7687
NEO4J_PASSWORD=neo4jpassword

# Redis（缓存，可选）
REDIS_HOST=localhost
```

### 9.2 启动命令

```bash
# 后端（开发）
uvicorn backend.main:app --reload --host 0.0.0.0 --port 8000

# 后端（生产，4 worker）
gunicorn backend.main:app -w 4 -k uvicorn.workers.UvicornWorker --bind 0.0.0.0:8000

# 前端（开发）
cd frontend && npm run dev

# 前端（生产构建）
cd frontend && npm run build     # 输出到 frontend/dist/
```

### 9.3 健康检查端点

```
GET /health          — 基础存活检查
GET /health/db       — StarRocks 连接检查
GET /health/llm      — LLM API 连通检查（发送最小请求）
GET /docs            — FastAPI 自动生成的 Swagger UI
GET /redoc           — ReDoc 格式 API 文档
```

---

## 10. 技术亮点

### 10.1 自我纠错的 NL2SQL

不是简单的"一次生成"，而是完整的纠错闭环：

- **表幻觉检测：** 检测 AI 编造的不存在表名 → 自动拉取真实 DDL → 重新生成（Auto-Heal）
- **EXPLAIN 预校验：** 执行前用数据库引擎本身验证语法 → 失败后 LLM 自我纠错（最多 2 次）
- **笛卡尔积拦截：** EXPLAIN 结果检测到 CROSS JOIN → 阻断执行 + 提示用户补充 JOIN 条件

### 10.2 全异步非阻塞架构

- Vanna 的 ChromaDB 调用（同步阻塞库）通过 `run_in_executor` 放入线程池（16 workers）
- 记忆提炼、OpenLineage 上报、自学习均使用 `asyncio.create_task` 后台执行，不影响响应延迟
- StarRocks 查询走 mysql-connector（同步）+ 线程池，保持主事件循环畅通

### 10.3 流式输出的用户体验

SSE 逐步返回各阶段进度，用户不需要等待全部完成：

```
① 正在分析您的问题...（立即显示，< 0.1s）
② 正在生成 SQL 查询语句...（LLM 生成中）
③ SQL 代码块显示（SQL 生成完立即展示，用户可先审阅）
④ 正在 StarRocks 中执行查询...
⑤ 数据表格 + 图表（查询返回后立即渲染）
⑥ AI 数据洞察摘要（流式文字）
⑦ 右侧血缘图更新
```

### 10.4 多方言 SQL 转换

sqlglot 支持 12+ 种 SQL 方言的相互转换，包括处理各方言特有语法：

- Hive 的 `LATERAL VIEW EXPLODE`
- StarRocks 的 `DUPLICATE KEY` 语法
- ClickHouse 的 `ArrayJoin`
- BigQuery 的 `UNNEST`

转换后实时校验目标方言语法，精确到行列号的错误报告。

### 10.5 图数据库驱动的血缘分析

选用 Neo4j 而非关系数据库存储血缘，充分利用图数据库的优势：

- N 跳 BFS 遍历用单条 Cypher 即可表达（关系数据库需要递归 CTE）
- 双向查询（上游/下游/双向）无需复杂 JOIN
- 自然支持"这张表影响哪些下游报表？"这类影响分析（Impact Analysis）查询

---

## 附录：项目文件结构

```
db_nl2sql/
├── backend/
│   ├── agent/
│   │   ├── orchestrator.py        # 意图分类 + Skill 调度（核心大脑）
│   │   ├── intent_router.py       # 意图规范化（字符串匹配容错）
│   │   ├── base_skill.py          # Skill 基类（LLM调用、SSE工具方法）
│   │   ├── prompts.py             # 所有 LLM Prompt 模板
│   │   └── skills/
│   │       ├── nl2sql_skill.py    # NL2SQL 9步流水线（最核心）
│   │       ├── lineage_skill.py   # 血缘查询 → Neo4j 图遍历
│   │       ├── schema_skill.py    # 表结构查询 → DDL 展示
│   │       ├── knowledge_skill.py # 文档 RAG → ChromaDB 检索
│   │       ├── sql_explain_skill.py # SQL 逐行解释
│   │       └── chat_skill.py      # 通用对话（兜底）
│   ├── api/
│   │   ├── auth.py                # JWT 认证端点（登录/刷新/注销）
│   │   ├── chat.py                # SSE 流式对话端点
│   │   ├── sessions.py            # 会话 CRUD
│   │   ├── lineage.py             # 血缘图谱 REST API（最大的 API 文件）
│   │   ├── learn.py               # 训练/校验端点
│   │   ├── admin.py               # 管理员接口（用户管理）
│   │   └── agent_memory.py        # 记忆系统 REST API
│   ├── db/
│   │   ├── starrocks.py           # StarRocks 连接 + EXPLAIN + 查询执行
│   │   ├── lineage_store.py       # Neo4j 图数据库异步操作
│   │   ├── session_store.py       # 会话/消息存储（MySQL/SQLite 双模式）
│   │   ├── user_store.py          # 用户/Refresh Token 存储
│   │   └── memory_models.py       # 记忆系统数据模型（SQLAlchemy）
│   ├── services/
│   │   ├── vanna_service.py       # Vanna + ChromaDB 封装（含线程池）
│   │   ├── lineage_service.py     # sqlglot 血缘解析引擎（核心服务）
│   │   ├── sql_safety.py          # SQL 安全检查（只读/LIMIT注入）
│   │   ├── qdrant_service.py      # 记忆向量服务
│   │   ├── redis_service.py       # Redis 缓存封装
│   │   └── openlineage_service.py # OpenLineage RunEvent 上报
│   ├── core/
│   │   └── security.py            # JWT 生成/验证，Token 哈希工具
│   ├── models/                    # Pydantic 数据模型（SSE事件/血缘/会话）
│   ├── config.py                  # 全局配置（pydantic-settings，30+ 配置项）
│   └── main.py                    # FastAPI 应用入口 + lifespan 初始化
│
├── frontend/
│   └── src/
│       ├── components/layout/
│       │   ├── LeftPanel.vue      # 会话列表 + 知识库卡片 + 训练入口
│       │   ├── MiddlePanel.vue    # 对话主区域 + 流式输入框
│       │   ├── RightPanel.vue     # 数据表格 + 查询结果血缘图
│       │   ├── LineageExplorer.vue # 血缘图谱探索器（完整独立功能）
│       │   └── SqlConverter.vue   # SQL 转换器 + 函数库（独立功能）
│       ├── stores/
│       │   ├── auth.ts            # 认证状态（token + 用户信息）
│       │   ├── chat.ts            # 对话状态 + SSE 集成
│       │   └── sessions.ts        # 会话列表状态
│       ├── composables/
│       │   ├── useSSE.ts          # SSE 流式请求（断线重连 + 超时）
│       │   ├── useShiki.ts        # Shiki 代码高亮（懒加载）
│       │   └── useIdentity.ts     # 匿名用户 ID（localStorage）
│       ├── api/index.ts           # 所有 REST API 调用（axios 封装）
│       ├── data/sqlFunctions.ts   # 25个SQL函数 × 多方言示例数据
│       └── types/                 # TypeScript 类型定义
│
├── backend/data/
│   ├── chroma/                    # ChromaDB 向量数据（DDL/SQL/DOC）
│   ├── qdrant/                    # Qdrant 向量数据（用户记忆）
│   └── all_ddls.json              # 合并后的 DDL 文件（用于批量训练）
│
├── KNOWLEDGE_BASE.md              # 知识库体系规划与训练指南
└── README.md                      # 本文档
```
