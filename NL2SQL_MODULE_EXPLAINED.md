# 🧠 NL2SQL 模块工作原理详解

> 自然语言转 SQL 的完整工作流程 — 从问题理解到查询执行

---

## 🎯 核心作用（一句话）

**将用户的自然语言问题（如"查昨天的 DAU"）转化成 SQL 查询语句，执行后返回结果、图表、血缘关系等完整的数据分析答案。**

---

## 📦 模块架构全景

```
┌──────────────────────────────────────────────────────────────────┐
│ 前端 (Vue3)                                                      │
├─────────────────────────────────────────────────────────────────┤
│ 用户输入："查昨天的 DAU"                                         │
│   ↓ POST /api/chat/stream (EventSource 监听)                   │
└──────────────────────────────────────────────────────────────────┘
                                ↓
┌──────────────────────────────────────────────────────────────────┐
│ 后端 FastAPI                                                     │
├──────────────────────────────────────────────────────────────────┤
│ backend/api/chat.py (SSE 端点)                                  │
│   ↓                                                              │
│ backend/agent/orchestrator.py (编排器)                          │
│   ├─ 1️⃣ 分类意图: "nl2sql" / "lineage" / "chat" / ...         │
│   ├─ 2️⃣ 查找对应 Skill                                         │
│   └─ 3️⃣ 委托给 NL2SQLSkill 处理                                │
│        ↓                                                         │
│ backend/agent/skills/nl2sql_skill.py (NL2SQL 技能)             │
│   ├─ Step 1️⃣ 生成 SQL                                          │
│   │      ↓ (调用 VannaService)                                  │
│   │   backend/services/vanna_service.py                         │
│   │      └─ RAG 检索相关 DDL + LLM 生成 SQL                    │
│   │                                                             │
│   ├─ Step 2️⃣ 表验证与自我修复                                 │
│   │   (如果表不存在，自动获取正确的 DDL 重新生成)               │
│   │                                                             │
│   ├─ Step 3️⃣ EXPLAIN 验证与自我纠正                           │
│   │   (EXPLAIN SQL，如果有错误，自动修正)                      │
│   │                                                             │
│   ├─ Step 4️⃣ 执行查询                                         │
│   │      ↓ (调用 StarRocksDB)                                   │
│   │   backend/db/starrocks.py                                   │
│   │      └─ 执行 SELECT，返回结果                              │
│   │                                                             │
│   ├─ Step 5️⃣ 生成图表                                         │
│   │      ↓ (调用 ChartService)                                  │
│   │   backend/services/chart_service.py                         │
│   │      └─ 自动推断图表类型（柱状图、折线图等）                │
│   │                                                             │
│   ├─ Step 6️⃣ 生成数据洞察                                     │
│   │      ↓ (调用 LLM 总结)                                      │
│   │   Qwen AI                                                   │
│   │      └─ 生成人类可读的文字摘要                              │
│   │                                                             │
│   ├─ Step 7️⃣ 解析 SQL 血缘                                     │
│   │      ↓ (调用 LineageService)                                │
│   │   backend/services/lineage_service.py                       │
│   │      └─ 解析 SELECT 语句，找出表依赖关系                    │
│   │                                                             │
│   └─ Step 8️⃣ 自我学习                                         │
│        (将问题-SQL 对保存到知识库)                              │
│                                                                 │
│ 各步骤通过 SSE (Server-Sent Events) 流式发送给前端              │
└──────────────────────────────────────────────────────────────────┘
                                ↓
┌──────────────────────────────────────────────────────────────────┐
│ SSE 事件流                                                       │
├──────────────────────────────────────────────────────────────────┤
│ thinking       → "正在生成 SQL..."                               │
│ sql_generated  → {"sql": "SELECT ...", "dialect": "starrocks"}  │
│ thinking       → "正在验证表..."                                 │
│ query_result   → {"columns": [...], "rows": [...]}              │
│ chart_config   → {"chart_type": "bar", "option": {...}}         │
│ summary        → "摘要：..."                                     │
│ lineage_config → {"nodes": [...], "edges": [...]}               │
│ done           → {"intent": "nl2sql"}                           │
└──────────────────────────────────────────────────────────────────┘
                                ↓
┌──────────────────────────────────────────────────────────────────┐
│ 前端 (Vue3 EventSource 接收)                                     │
├──────────────────────────────────────────────────────────────────┤
│ 渐进式渲染：                                                     │
│ 1. 显示"正在生成 SQL..."                                        │
│ 2. 显示生成的 SQL                                               │
│ 3. 显示查询结果表格                                             │
│ 4. 显示图表                                                     │
│ 5. 显示数据摘要                                                 │
│ 6. 显示血缘图                                                   │
└──────────────────────────────────────────────────────────────────┘
```

---

## 🔄 详细工作流程（8 个核心步骤）

### 📍 总入口：POST /api/chat/stream

**文件位置**：`backend/api/chat.py`（第 43-120 行）

```python
@router.post("/stream")
async def chat_stream(req: ChatRequest):
    """
    SSE endpoint for streaming agent responses.
    """
    # 1. 验证 session 存在
    session = await store.get_session(req.session_id)
    
    # 2. 获取 orchestrator（编排器）
    orchestrator = get_orchestrator()
    
    # 3. 开启 SSE 流
    async def generate() -> AsyncGenerator[bytes, None]:
        # SSE 消息流与心跳并发
        async for chunk in orchestrator.chat_stream(
            req.session_id,
            req.message,
            mode=req.mode,
        ):
            yield chunk
```

**时序**：用户点击"问我"→ 前端 POST → 后端立即返回 SSE 连接 → 开始流式输出事件

---

### 🎯 Step 1：意图分类（Intent Classification）

**文件位置**：`backend/agent/orchestrator.py`（第 202-226 行）

```
输入：用户消息 "查昨天的 DAU"
    ↓
调用 LLM (Qwen) 分类意图
    ↓
系统 Prompt：
  "你是一个意图分类器，识别用户的意图：
   - nl2sql: 用户要查询数据库（SELECT 查询）
   - lineage: 用户要查看数据血缘
   - chat: 一般的聊天
   - incident: 生产问题处理
   - ...
   
   输出仅一个英文单词，无其他内容。"
    ↓
LLM 响应："nl2sql"
    ↓
输出：intent = "nl2sql"
```

**效果**：确定用户想要的操作，路由到相应的 Skill

---

### 🏃 Step 2：路由到 NL2SQLSkill

**文件位置**：`backend/agent/orchestrator.py`（第 187-198 行）

```python
# 查表找到相应 Skill
skill = self._skills.get("nl2sql")  # NL2SQLSkill 实例

# 委托给 Skill 处理
async for chunk in skill.handle(
    question="查昨天的 DAU",
    context=[...],  # 历史对话上下文
    session_id="...",
):
    yield chunk  # 流式输出
```

---

### 💡 Step 3：生成 SQL

**文件位置**：`backend/agent/skills/nl2sql_skill.py`（第 57-78 行）

```python
yield self._thinking("正在生成 SQL 查询语句...")

sql = await self._vanna.generate_sql(question, context)
```

**内部流程**（backend/services/vanna_service.py 第 147-197 行）：

```
Step 3.1 - RAG 检索相关 DDL
─────────────────────────
问题："查昨天的 DAU"
    ↓
向量化问题：embedding("查昨天的 DAU") = [0.12, 0.45, ...]（768 维向量）
    ↓
在 ChromaDB 中搜索相似的 DDL
    ↓
找到：
  - 表：dwm.dwm_user_active_1d
    DDL：CREATE TABLE ... (
      `dt` DATE,
      `dau` BITMAP COMMENT '日活用户',
      ...
    )
  - 表：dwd.dwd_user_event
    DDL：CREATE TABLE ... (...)
    ↓
【Prompt 构建】
系统 Prompt + 检索到的 DDL + 用户问题
    ↓
Step 3.2 - 调用 Qwen 生成 SQL
─────────────────────────
Prompt：
  "你是数据分析师。根据以下表结构，生成 StarRocks SQL 查询。
   
   表结构：
   CREATE TABLE dwm.dwm_user_active_1d (
     dt DATE NOT NULL,
     dau BITMAP NOT NULL COMMENT '日活用户',
     PRIMARY KEY (dt)
   ) ENGINE=OLAP;
   
   问题：查昨天的 DAU
   
   输出仅 SQL，无其他内容。"
    ↓
Qwen 响应：
  "SELECT bitmap_count(dau) AS DAU 
   FROM dwm.dwm_user_active_1d 
   WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)"
    ↓
输出：SQL 字符串
```

**关键概念**：
- **RAG（检索增强生成）**：不是凭空想象，而是从知识库检索相关信息后再生成
- **ChromaDB**：存储 DDL 的向量数据库，支持语义相似度搜索
- **Embedding**：将文本转成高维向量，用于相似度比较

---

### ✅ Step 4：表验证 & 自我修复

**文件位置**：`backend/agent/skills/nl2sql_skill.py`（第 87-92 行）

```python
sql, heal_chunks = await self._validate_and_heal_sql(sql, question, context)
for chunk in heal_chunks:
    yield chunk
```

**流程**（第 278-348 行）：

```
生成的 SQL：
  SELECT bitmap_count(dau) AS DAU 
  FROM dwm.dwm_user_active_1d 
  WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)
    ↓
Step 4.1 - 提取表名
─────────────────────
表名：["dwm.dwm_user_active_1d"]
    ↓
Step 4.2 - 检查表是否存在于 StarRocks
─────────────────────
查询：SHOW CREATE TABLE dwm.dwm_user_active_1d
    ↓
✅ 表存在
    ↓
返回原 SQL，继续下一步

【如果表不存在的情况】
❌ 表不存在（AI 生成错误）
    ↓
触发【自我修复】：
  1. 调用 get_all_ddls() 从 StarRocks 获取所有真实表的 DDL
  2. 批量训练进 ChromaDB
  3. 基于真实 Schema 重新生成 SQL
  4. 返回修复后的 SQL
```

**自我修复示例**：

```
AI 错误生成：SELECT * FROM user_order （表名错误）

系统发现表不存在后：
1. 告诉用户："检测到 AI 生成了不存在的表名 (user_order)，正在自动修复..."
2. 从 StarRocks 获取所有表：["dwm_user_active_1d", "dwd_user_event", ...]
3. 注入知识库
4. 重新生成：SELECT * FROM dwm_user_active_1d （正确表名）
```

---

### 🔍 Step 5：EXPLAIN 验证 & 自我纠正

**文件位置**：`backend/agent/skills/nl2sql_skill.py`（第 94-99 行）

```python
sql, explain_chunks = await self._explain_and_correct(sql, question, context)
for chunk in explain_chunks:
    yield chunk
```

**流程**（第 202-274 行）：

```
SQL：SELECT bitmap_count(dau) AS DAU FROM dwm.dwm_user_active_1d 
    WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)
    ↓
Step 5.1 - EXPLAIN 预验证
─────────────────────
执行：EXPLAIN SELECT bitmap_count(dau) ...
    ↓
【成功情况】
✅ EXPLAIN 返回执行计划
    检查：是否有警告（如笛卡尔积、全表扫描等）
    如果无严重警告 → 通过验证，继续执行
    
【失败情况】
❌ EXPLAIN 返回错误（如 "Unknown table" 或语法错误）
    ↓
Step 5.2 - 自动纠正（最多 2 次）
─────────────────────────────
调用：vanna.generate_sql_with_feedback(
    question="查昨天的 DAU",
    prev_sql="...", （失败的 SQL）
    error_msg="...",  （StarRocks 返回的错误信息）
    context=[...],   （对话历史）
)
    ↓
Vanna 调用 LLM 纠正：
  "你之前生成的 SQL 执行时报错：Unknown table 'user_active'
   请根据错误信息修正。
   原始问题：查昨天的 DAU
   上一次生成的 SQL：SELECT ... FROM user_active ...
   错误：Unknown table 'user_active'
   
   请生成修正后的 SQL。"
    ↓
LLM 纠正：
  "SELECT ... FROM dwm.dwm_user_active_1d ..." （修正表名）
    ↓
再次 EXPLAIN 验证
    ↓
如果仍然失败（重试 2 次后仍未成功）：
  返回错误 → 用户可调用 /api/lineage/training/auto-ddl 重新训练
```

**检测到的危险模式**（backend/db/starrocks.py 第 285-318 行）：

```python
# 1. 笛卡尔积（CROSS JOIN）
if "CROSS JOIN" in plan_text or "NESTLOOP" in plan_text:
    warn("⛔ 笛卡尔积，查询代价极高，已阻断")

# 2. 全表扫描
if "FULL" in plan_text and "SCAN" in plan_text:
    warn("⚠️ 全表扫描，建议加分区过滤")

# 3. 扫描行数过多（>1 亿）
if max(cardinalities) > 100_000_000:
    warn("⚠️ 将扫描超过 1 亿行，请优化")
```

---

### 🚀 Step 6：执行查询

**文件位置**：`backend/agent/skills/nl2sql_skill.py`（第 101-124 行）

```python
yield self._thinking("正在 StarRocks 中执行查询...")

try:
    columns, rows = await self._starrocks.execute_query(sql, max_rows=MAX_RESULT_ROWS)
except Exception as exc:
    if "unknown table" in err.lower():
        yield self._error("提示：请调用 /api/lineage/training/auto-ddl...")
    return

yield make_sse_message(
    SSEEventType.RESULT,
    QueryResultData(
        columns=columns,  # ["DAU"]
        rows=rows[:200],  # [[1234567]]
        total=len(rows),  # 1
        truncated=False,
    ),
)
```

**内部流程**（backend/db/starrocks.py）：

```
SQL：SELECT bitmap_count(dau) ... WHERE dt = '2026-04-07'
    ↓
【线程池执行】（不阻塞 FastAPI 事件循环）
  1. 获取 MySQL 连接（连接池）
  2. 设置会话级只读模式：SET SESSION transaction_read_only = ON
  3. 设置查询超时：SET query_timeout = 60
  4. 设置内存限制：SET query_mem_limit = 2GB
  5. 执行 SQL：cursor.execute(sql)
  6. 提取列名和行数据
  7. 序列化非 JSON 类型（日期、十进制数等）
  8. 返回 (columns, rows)
```

**安全保障**（3 层防御）：

```
1️⃣ 应用层：执行前检查 SQL 是否只读
2️⃣ SQL 层：所有连接都设置了 transaction_read_only = ON
3️⃣ 业务层：LIMIT 限制最多返回 500 行
```

---

### 📊 Step 7：生成图表

**文件位置**：`backend/agent/skills/nl2sql_skill.py`（第 126-133 行）

```python
if columns and rows:
    yield self._thinking("正在生成可视化图表...")
    chart = cs.infer_and_build(columns, rows, question=question)
    yield make_sse_message(
        SSEEventType.CHART,
        ChartConfigData(chart_type=chart["chart_type"], option=chart["option"]),
    )
```

**流程**（backend/services/chart_service.py）：

```
输入：
  columns = ["DAU"]
  rows = [[1234567]]
  question = "查昨天的 DAU"
    ↓
自动推断图表类型：
  1. 列数 = 1 → 不能画表格图，改用数字卡片
  2. 列数 = 2 → 可能是柱状图或折线图
  3. 时间序列数据（如 dt, value） → 折线图
  4. 分类数据（如 category, count） → 柱状图
  5. 多个数值 → 散点图或气泡图
    ↓
生成 ECharts 配置
    ↓
返回：
  {
    "chart_type": "gauge" (仪表盘),
    "option": {
      "series": [{"data": [1234567], ...}],
      ...（ECharts 完整配置）
    }
  }
```

---

### 📝 Step 8：生成数据洞察摘要

**文件位置**：`backend/agent/skills/nl2sql_skill.py`（第 135-164 行）

```python
yield self._thinking("正在生成数据洞察摘要...")

summary_prompt = SQL_RESULT_SUMMARY_PROMPT.format(
    question="查昨天的 DAU",
    sql="SELECT ...",
    total=1,
    columns="DAU",
    sample_rows="1234567",
)

summary_text = await self._call_llm([...], temperature=0.3, max_tokens=300)

yield make_sse_message(SSEEventType.SUMMARY, SummaryData(text=summary_text))
```

**Prompt 示例**：

```
你是数据分析师。根据以下 SQL 查询结果，生成简洁的中文摘要（1-2 句话）。

问题：查昨天的 DAU
SQL：SELECT bitmap_count(dau) AS DAU FROM dwm.dwm_user_active_1d 
     WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)
结果总行数：1
列名：DAU
示例数据（前 5 行）：
1234567

摘要：
```

**LLM 输出**：

```
昨天（2026-04-07）的日活用户数为 123 万，较前日基本持平。
```

---

### 🔗 Step 9：解析 SQL 血缘

**文件位置**：`backend/agent/skills/nl2sql_skill.py`（第 166-184 行）

```python
yield self._thinking("正在解析 SQL 血缘关系...")

from backend.models.lineage import WarehouseType
processed = preprocess_sql(sql)
select_event = extract_select_lineage(processed, "starrocks", WarehouseType.REALTIME)

if select_event:
    g6 = lineage_events_to_g6([select_event], include_columns=False)
    if g6.nodes:
        yield make_sse_message(
            SSEEventType.LINEAGE,
            LineageConfigData(
                nodes=[...],  # [{"id": "dwm.dwm_user_active_1d", "label": "...", ...}]
                edges=[...],  # []（此例中没有依赖）
            ),
        )
```

**流程**（backend/services/lineage_service.py）：

```
SQL：SELECT bitmap_count(dau) AS DAU 
     FROM dwm.dwm_user_active_1d 
     WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)
    ↓
解析：
  - 输出表：无（这是 SELECT，不是 INSERT/CREATE）
  - 输入表：[dwm.dwm_user_active_1d]
  - 字段血缘：无（简单 SELECT，没有复杂转换）
    ↓
生成 G6 图谱：
  节点：
    - {"id": "dwm.dwm_user_active_1d", "label": "dwm_user_active_1d"}
  边：[]
    ↓
前端渲染 G6 可视化图谱
```

---

### 💾 Step 10：自我学习

**文件位置**：`backend/agent/skills/nl2sql_skill.py`（第 186-187 行）

```python
# 后台异步运行，不阻塞 SSE 流
asyncio.create_task(self._learn(question, sql))
```

**流程**（第 352-356 行）：

```
问题："查昨天的 DAU"
SQL："SELECT bitmap_count(dau) AS DAU FROM dwm.dwm_user_active_1d 
     WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)"
    ↓
保存到知识库：
  vanna.train_sql(
    question="查昨天的 DAU",
    sql="SELECT ...",
  )
    ↓
【内部】
  1. 向量化问题和 SQL
  2. 存入 ChromaDB
    ↓
【效果】
  下次用户问"DAU 昨天多少"时，RAG 会找到这条示例，
  AI 生成的 SQL 质量会更好
```

---

## 📊 SSE 事件流时序图

```
时间 ────────────────────────────────────────────────────────────
T0   [用户发送消息]
     POST /api/chat/stream {"session_id": "...", "message": "查昨天的 DAU"}
     ↓
     后端开启 SSE 连接，返回 200 OK
     前端 EventSource 开始监听

T0+100ms
     ← SSE: event: thinking
          data: {"text": "正在分析您的问题..."}
     
T0+200ms
     ← SSE: event: thinking
          data: {"text": "正在生成 SQL 查询语句..."}

T0+1s (LLM 调用时间)
     ← SSE: event: sql_generated
          data: {"sql": "SELECT bitmap_count(dau) ... WHERE dt = ...", "dialect": "starrocks"}

T0+1.5s
     ← SSE: event: thinking
          data: {"text": "正在验证表..."}

T0+2s
     ← SSE: event: thinking
          data: {"text": "正在 StarRocks 中执行查询..."}

T0+2.5s (DB 查询时间)
     ← SSE: event: query_result
          data: {"columns": ["DAU"], "rows": [[1234567]], "total": 1, "truncated": false}

T0+3s
     ← SSE: event: thinking
          data: {"text": "正在生成可视化图表..."}

T0+3.5s
     ← SSE: event: chart_config
          data: {"chart_type": "gauge", "option": {...ECharts 配置...}}

T0+4s
     ← SSE: event: thinking
          data: {"text": "正在生成数据洞察摘要..."}

T0+4.5s (LLM 调用)
     ← SSE: event: summary
          data: {"text": "昨天（2026-04-07）的日活用户数为 123 万..."}

T0+5s
     ← SSE: event: thinking
          data: {"text": "正在解析 SQL 血缘关系..."}

T0+5.5s
     ← SSE: event: lineage_config
          data: {"nodes": [...], "edges": [...], "target_table": "..."}

T0+6s
     ← SSE: event: done
          data: {"intent": "nl2sql"}

[SSE 连接关闭]
```

---

## 🛡️ 安全机制详解

### 1. 只读 SQL 保证

```python
# backend/services/sql_safety.py
def is_readonly_sql(sql: str) -> bool:
    """检查 SQL 是否只包含 SELECT/SHOW，拒绝 INSERT/UPDATE/DELETE/DROP 等"""
    
    # 黑名单关键词
    dangerous = ["INSERT", "UPDATE", "DELETE", "DROP", "CREATE", "ALTER", 
                 "TRUNCATE", "REPLACE", "GRANT", "REVOKE"]
    
    # 检查 SQL 是否包含这些关键词
    for word in dangerous:
        if word in sql.upper():
            return False
    
    return True
```

**应用位置**：
- Step 3 后检查生成的 SQL
- Step 5 自我纠正后检查
- Step 8 自我学习时检查（拒绝保存写操作的 SQL）

### 2. 表名白名单检查

```python
# Step 4 中的表验证
exist_map = await self._starrocks.check_tables_exist(table_names)
missing = [t for t, ok in exist_map.items() if not ok]

# 如果有找不到的表，自动获取正确的 DDL 重新生成
```

### 3. 执行前的 EXPLAIN 验证

```
检测危险的查询模式：
- 笛卡尔积（CROSS JOIN）→ 阻止执行
- 全表扫描（FULL SCAN）→ 警告
- 大数据量（>1 亿行）→ 警告
```

### 4. 会话级只读模式

```python
# 每条连接都执行
cursor.execute("SET SESSION transaction_read_only = ON")
```

即使 SQL 注入绕过了应用层检查，数据库层也会拒绝写操作。

### 5. 查询结果限制

```python
MAX_RESULT_ROWS = 500  # 最多返回 500 行

# 注入 LIMIT 到没有 LIMIT 的 SQL
sql = inject_limit_if_missing(sql, limit=500)
```

防止恶意查询返回过大的数据集。

---

## 🔧 核心配置（.env）

```dotenv
# LLM 配置
QWEN_MODEL=qwen-plus  # 可改为 qwen-turbo（快）或 qwen-max（慢但准确）
DASHSCOPE_API_KEY=sk-...

# StarRocks 配置
STARROCKS_HOST=localhost
STARROCKS_PORT=9030
STARROCKS_USER=root
STARROCKS_PASSWORD=...
STARROCKS_DATABASE=dwm

# Vanna ChromaDB 向量库
CHROMA_DB_PATH=backend/data/chroma/

# 对话上下文
CONTEXT_WINDOW_TURNS=10  # 保留最近 10 轮对话
```

---

## 📈 性能特征

| 步骤 | 平均耗时 | 说明 |
|------|---------|------|
| 意图分类 | 500ms | LLM 调用（分类器） |
| 生成 SQL | 1-2s | LLM 调用（Vanna RAG） |
| 表验证 | 200-500ms | 数据库查询 |
| EXPLAIN 验证 | 100-300ms | 数据库查询 |
| 执行查询 | 200ms-10s | 取决于查询复杂度和数据量 |
| 生成图表 | <100ms | 本地计算 |
| 生成摘要 | 1s | LLM 调用 |
| 血缘解析 | 50-200ms | 本地 SQL 解析 |
| **总耗时** | **4-15s** | 典型的 NL2SQL 请求 |

---

## 🎯 使用示例

### 场景 1：简单查询

```
用户问："查昨天的 DAU"
    ↓
AI 生成：SELECT bitmap_count(dau) FROM dwm.dwm_user_active_1d 
         WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)
    ↓
表验证：✅ dwm.dwm_user_active_1d 存在
    ↓
EXPLAIN：✅ 执行计划有效
    ↓
执行：✅ 返回 1 行结果
    ↓
前端显示：1234567（日活用户数）
```

### 场景 2：AI 生成错误表名

```
用户问："查用户订单"
    ↓
AI 生成：SELECT * FROM user_order （表名错误）
    ↓
表验证：❌ user_order 不存在！
    ↓
自动修复：
  1. 获取所有真实表：["dwm_order", "dwd_order_detail", ...]
  2. 注入知识库
  3. 重新生成：SELECT * FROM dwm_order （正确表名）
    ↓
继续执行流程...
```

### 场景 3：SQL 语法错误

```
用户问："查 DAU 与 GMV 的关系"
    ↓
AI 生成：SELECT dau, gmv FROM dwm_user_active_1d CROSS JOIN dwm_order
        （笛卡尔积，极其耗时！）
    ↓
EXPLAIN 验证：❌ 检测到笛卡尔积！
    ↓
自我纠正：
  1. 告诉 AI："上次 SQL 生成了笛卡尔积，已被阻止"
  2. AI 重新生成：SELECT * FROM dwm_user_active_1d a 
                  JOIN dwm_order b ON a.user_id = b.user_id
    ↓
EXPLAIN：✅ 通过验证
    ↓
继续执行...
```

---

## 🔍 调试与监控

### 查看日志

```bash
# 在启动后端的终端查看实时日志
# 会显示：
[INFO] Intent: nl2sql | message: "查昨天的 DAU"
[INFO] Generated SQL (RAG): SELECT bitmap_count(dau) ...
[INFO] StarRocks query OK: 1 rows, 1 cols
[INFO] Auto-heal: trained 50 DDLs
```

### 监控 ChromaDB 知识库

```python
import asyncio
from backend.services.vanna_service import get_vanna_service

async def check_kb():
    vanna = get_vanna_service()
    await vanna.initialize()
    counts = await vanna.get_training_data_count()
    print(counts)
    # {
    #   "total_documents": 150,
    #   "documentation_count": 50,
    #   "sql_count": 50,
    #   "ddl_count": 50
    # }

asyncio.run(check_kb())
```

### 测试端到端流程

```bash
# 创建会话
SESSION_ID=$(curl -s -X POST http://localhost:8000/api/sessions | jq -r '.session_id')

# 发送问题（非流式）
curl -X POST http://localhost:8000/api/chat/stream \
  -H "Content-Type: application/json" \
  -H "Accept: text/event-stream" \
  -d "{\"session_id\": \"$SESSION_ID\", \"message\": \"查昨天的 DAU\"}" \
  --no-buffer

# 输出会是一系列 SSE 事件
```

---

## 总结

```
NL2SQL 的完整流程：

【前端】用户提问
   ↓
【Orchestrator】分类意图 → NL2SQL
   ↓
【NL2SQLSkill】执行以下步骤：
  1. 生成 SQL（RAG + LLM）
  2. 表验证 & 自我修复
  3. EXPLAIN 验证 & 自我纠正
  4. 执行查询
  5. 生成图表
  6. 生成摘要
  7. 解析血缘
  8. 自我学习（后台）
   ↓
【SSE 流】实时推送各阶段结果给前端
   ↓
【前端】渐进式渲染：思考 → SQL → 结果 → 图表 → 摘要 → 血缘

【关键创新】
✅ 自动修复：表名错误 → 自动获取 DDL 重新生成
✅ 自我纠正：SQL 语法错误 → 基于错误信息自动修正（最多 2 次）
✅ 智能防护：只读检查、危险模式检测、EXPLAIN 预验证
✅ 自我学习：每个成功的查询都被保存，提升后续 AI 生成质量
✅ 流式输出：不必等待全部完成，实时看到进度
```

祝使用愉快！🚀
