# 数仓智能血缘分析系统 — 需求文档

## 1. 项目背景与目标

- **项目名称**：数仓智能血缘分析系统（db_nl2sql）
- **目标用户**：数仓分析师、数据运维人员
- **核心价值**：通过自然语言查询数仓、自动生成并执行只读 SQL；同时提供表级/列级血缘解析与可视化，以及 Schema 与业务词典训练能力，提升查询准确率与可维护性。

---

## 2. 功能需求

### 2.1 自然语言转 SQL（NL2SQL）

| 需求项 | 描述 | 验收要点 |
|--------|------|----------|
| 自然语言输入 | 用户用中文/英文描述查询意图，系统生成并执行 SQL | 支持“查某表某指标”“最近 N 天”等常见表述 |
| 只读执行 | 仅允许 SELECT/SHOW 等只读语句，拒绝 INSERT/UPDATE/DELETE/DDL | 执行前校验（sql_safety），写操作返回明确错误 |
| 流式反馈 | 思考过程、生成 SQL、查询结果、图表与血缘以 SSE 流式推送到前端 | 事件类型：thinking、sql_generated、query_result、chart_config、lineage_config、done/error |
| 结果展示 | 表格数据 + 可选图表（柱状/饼/折线等）+ 相关表血缘图 | 前端 RightPanel 多 Tab 展示 |
| 纠错与重试 | 执行失败时支持自动/手动修正 SQL 后重试 | 见 Phase 2 测试指南中 SSE 纠错流程 |

### 2.2 会话管理

| 需求项 | 描述 | 验收要点 |
|--------|------|----------|
| 会话列表 | 支持多会话，列表展示标题、时间等 | GET /api/sessions，分页 limit/offset |
| 创建/重命名/删除 | 新建会话、修改标题、删除会话 | POST/PATCH/DELETE /api/sessions |
| 消息历史 | 按会话拉取历史消息（含 role、content、sql、chart_type 等） | GET /api/sessions/{id}/messages |
| 持久化 | 会话与消息落库 SQLite，重启不丢失 | sessions.db，sessions + messages 表 |

### 2.3 血缘分析

| 需求项 | 描述 | 验收要点 |
|--------|------|----------|
| 表血缘图 | 指定表名获取其上下游表级血缘，以 血缘图展示 | GET /api/lineage/table/{table_name} 或 GET /api/lineage/neighbors/{table_name} |
| 懒加载邻居 | 按需加载 N 跳上下游，避免一次性加载全库 | GET /api/lineage/neighbors/{table_name}?depth=&direction= |
| SQL 解析 | 输入任意 SQL 字符串，解析得到表级/列级血缘并返回图谱数据 | POST /api/lineage/analyze，支持 dialect、enable_column_lineage、dag_id/task_id/executor |
| 目录扫描 | 从配置的 Realtime/Batch SQL 目录扫描血缘并统计 | GET /api/lineage/scan，支持 force 刷新缓存 |
| 手动补丁 | 对无 SQL 血缘的链路（如 DataX、Python）做手动补录 | CRUD：GET/POST/DELETE/PATCH /api/lineage/patches |
| 补丁生效 | 仅启用（active）的补丁参与血缘合并 | list_patches(active_only=true) |

### 2.4 Schema 与业务词典训练

| 需求项 | 描述 | 验收要点 |
|--------|------|----------|
| DDL 训练 | 将 StarRocks 表结构（DDL）注入 Vanna 知识库 | POST /api/lineage/training/ddl，可选 tables、documentation |
| 一键自动 DDL | 从 StarRocks 拉取当前库全部表 DDL 并训练，异步执行 | POST /api/lineage/training/auto-ddl，前端轮询 status 直至完成 |
| 训练状态 | 查询当前训练数据条数及 auto-ddl 任务状态 | GET /api/lineage/training/status，返回 training_data、auto_ddl.running/result/error |
| 业务词典 | 术语→表+说明+示例 SQL，提升 NL2SQL 准确率 | POST /api/lineage/training/glossary，body 为 entries 数组 |

### 2.5 系统与运维

| 需求项 | 描述 | 验收要点 |
|--------|------|----------|
| 健康检查 | 服务存活、数据库连通、LLM 连通 | GET /health，GET /health/db，GET /health/llm |
| 前端联调 | 跨域与 API 基地址可配置 | CORS 允许前端源；VITE_API_BASE 指向后端 |
| SSE 稳定性 | 长时推理期间不断开（云 LB 空闲超时） | 每 15s 心跳注释；可选 Nginx 关缓冲 |
| 断线重连 | 网络异常时前端自动重试若干次 | useSSE 指数退避，最多 3 次 |
| 生产部署 | 可选 Nginx 反向代理、OpenLineage 上报 Marquez | 见 Phase 4 测试指南 |

---

## 3. 非功能需求

| 类型 | 要求 |
|------|------|
| 安全 | StarRocks 仅只读；API Key/密码走环境变量；前端不直连库 |
| 性能 | 查询结果截断（如 500 行）；StarRocks 可配置 query_timeout、mem_limit |
| 可用性 | 健康检查可被 K8s/负载均衡探测；SSE 心跳与重连降低断连率 |
| 可维护性 | 配置集中 config.py + .env；日志统一格式；Phase 测试指南覆盖主要路径 |

---

## 4. 依赖与约束

- **后端**：Python 3.10+，FastAPI、Vanna、ChromaDB、StarRocks（MySQL 协议）、SQLite、阿里云百炼（Qwen）。
- **前端**：Node 18+，Vue 3、TypeScript、Vite、Pinia、Axios、ECharts、Vue Flow + Dagre。
- **外部**：需可用的阿里云百炼 API Key；数仓为 StarRocks（或兼容 MySQL 协议）；血缘扫描依赖本地或挂载的 SQL 文件目录（可选）。

---

## 5. 验收阶段划分（与测试指南对应）

| 阶段 | 文档 | 主要内容 |
|------|------|----------|
| Phase 1 | PHASE1_TESTING_GUIDE.md | 血缘、块注释 DDL 等基础能力 |
| Phase 2 | PHASE2_TESTING_GUIDE.md | 后端 API、DDL 训练、Schema 校验、SSE 对话流与纠错 |
| Phase 3 | PHASE3_TESTING_GUIDE.md | 前端联调、会话 UI、Schema 训练按钮、NL2SQL 全链路、血缘图谱、会话持久化、字段对齐 |
| Phase 4 | PHASE4_TESTING_GUIDE.md | Nginx、SSE 断线重连、OpenLineage 上报、生产配置 |
