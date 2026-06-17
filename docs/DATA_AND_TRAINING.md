# 数据准备与训练操作指南

> 适用于：数仓智能血缘分析系统  
> 目标：说明有哪些"库"、各自存放什么、如何一步步准备数据并完成训练。

---

## 一、系统中的"库"与作用

系统涉及四类存储，各自职责独立：

| 库/存储 | 路径 | 存放内容 | 作用 |
|--------|------|----------|------|
| **ChromaDB 向量库** | `backend/data/chroma`（可由 `CHROMA_DB_PATH` 覆盖） | DDL 文本、业务文档、问句-SQL 对 | **Text-to-SQL 的 RAG 知识库**：用户问"日活"时，检索到对应表和示例 SQL，生成准确查询 |
| **SQLite 会话库** | `backend/data/sessions.db`（可由 `SESSION_DB_PATH` 覆盖） | 会话、消息、手动血缘补丁（`lineage_patches` 表） | 对话历史持久化；补丁用于无 SQL 的 ETL 流向（如 DataX），在血缘图中合并展示 |
| **SQL 文件目录** | `bigdata_realtime_dir` / `bigdata_batch_dir`（见 `backend/config.py`） | 磁盘上的 StarRocks/Spark SQL 脚本文件 | **血缘扫描**：解析 SQL 得到表/列依赖，供"按表查血缘"和邻居懒加载使用；不参与训练 |
| **UDF 映射文件** | `backend/data/udf_mappings.yaml` | 函数名 → 依赖参数位置 | **列级血缘**：解析 UDF 时确定来源列，不写入任何数据库 |

**结论：需要"训练"的只有 ChromaDB**（DDL + 业务文档 + 示例 SQL）。

---

## 二、需要准备的数据

### 2.1 Schema（表结构）— 必做

- **来源**：StarRocks 当前库（`STARROCKS_DATABASE`）下所有表的 `CREATE TABLE` DDL
- **用途**：让模型知道有哪些表、哪些列、字段类型，才能生成合法 SQL
- **放入**：通过"同步 Schema 训练"自动从 StarRocks 拉取并写入 **ChromaDB**，无需手写文件
- **字段示例**：

```sql
CREATE TABLE `ads`.`ads_user_active_daily` (
  `dt`          date    NOT NULL COMMENT '分区日期',
  `dau`         bigint  COMMENT '日活跃用户数（bitmap_count 后的结果）',
  `new_users`   bigint  COMMENT '当日新增用户数'
) COMMENT '广告域-日活宽表'
PARTITION BY RANGE(`dt`)()
DISTRIBUTED BY HASH(`dt`) BUCKETS 10;
```

---

### 2.2 业务术语与示例 SQL — 强烈建议

这是提升 NL2SQL 准确率最关键的一步。

**每条记录包含：**

| 字段 | 说明 | 示例 |
|------|------|------|
| `term` | 用户常说的业务词 | `"日活"` |
| `table` | 主要对应的表（schema.table） | `"ads.ads_user_active_daily"` |
| `description` | 字段含义、分区规则、特殊类型用法（重点写 bitmap、hll 等） | `"dt 为分区字段，dau 为已聚合的日活数"` |
| `sample_sql` | 一条正确的示例 SQL（少样本学习，可选） | `"SELECT dt, dau FROM ... WHERE dt = ..."` |

**放入**：通过 `POST /api/lineage/training/glossary` 接口写入 **ChromaDB**（doc 类型 + 可选 sql 类型）。

完整示例文件见 `backend/data/glossary_example.json`。

---

### 2.3 手动血缘补丁 — 可选

- **场景**：DataX 全量同步、Python 脚本、Flink Job 等**没有 SQL 文件**的 ETL 流向
- **用途**：在血缘图中与自动解析的血缘一起显示，补全数据流向
- **放入**：通过 `POST /api/lineage/patches` 写入 **SQLite** 的 `lineage_patches` 表

完整示例文件见 `backend/data/patches_example.json`。

---

### 2.4 SQL 脚本目录 — 可选（用于血缘扫描）

- **场景**：已有历史 ETL SQL 脚本文件（StarRocks 建表/INSERT、Spark SQL 等）
- **用途**：系统扫描这些文件解析表级/列级血缘，不参与 NL2SQL 训练
- **放入**：不写入任何库，只需把文件放到配置的目录中

在 `backend/.env` 中配置目录路径：

```bash
BIGDATA_REALTIME_DIR=/你的路径/starrocks   # StarRocks SQL 脚本目录
BIGDATA_BATCH_DIR=/你的路径/spark          # Spark SQL 脚本目录
```

或直接修改 `backend/config.py` 中的默认值。

---

### 2.5 UDF 映射 — 可选

- **场景**：SQL 中使用了自定义函数（UDF），需要追踪其来源列的列级血缘
- **放入**：编辑 `backend/data/udf_mappings.yaml`，不写入 ChromaDB
- **示例**（已内置 `bitmap_count`、`hll_union_agg` 等）：

```yaml
mappings:
  - function_name: "my_custom_udf"
    depends_columns: [0, 1]      # 第 1、2 个参数为来源列
    description: "自定义业务计算 UDF"
```

---

## 三、一步步操作：训练与配置顺序

### 步骤 1：确认环境与连接

1. 复制环境变量模板（若 `backend/.env` 不存在）：

```bash
cp backend/.env.example backend/.env
```

2. 编辑 `backend/.env`，填写真实值：

```bash
DASHSCOPE_API_KEY=sk-你的阿里云百炼key
STARROCKS_HOST=你的StarRocks主机IP
STARROCKS_PORT=9030
STARROCKS_USER=root          # 建议用只读账号 nl2sql_ro
STARROCKS_PASSWORD=你的密码
STARROCKS_DATABASE=ads       # 改为实际的默认数据库
```

3. 验证 StarRocks 可连（可选）：

```bash
# 用 mysql 客户端测试
mysql -h 你的StarRocks主机 -P 9030 -u root -p
```

4. 启动后端：

```bash
cd /Users/mac/Desktop/code/db_nl2sql
bash start.sh
```

5. 启动前端（另开终端）：

```bash
cd /Users/mac/Desktop/code/db_nl2sql/frontend
npm run dev
```

---

### 步骤 2：同步 Schema 训练（DDL → ChromaDB）

**触发方式 A — 前端按钮（推荐）：**

1. 打开前端（`http://localhost:5173`）
2. 点击左侧面板的 **「同步 Schema 训练」** 按钮
3. 等待按钮从"训练中..."变为"训练完成"

**触发方式 B — 接口直接调用：**

```bash
# 启动异步训练（立即返回）
curl -X POST http://localhost:8000/api/lineage/training/auto-ddl

# 轮询训练状态，直到 auto_ddl.running 为 false
curl http://localhost:8000/api/lineage/training/status | python3 -m json.tool
```

**验证结果：**

```bash
curl http://localhost:8000/api/lineage/training/status | python3 -m json.tool
# 期望输出：
# {
#   "training_data": {
#     "total": 25,    ← 表示共 25 条训练数据
#     "ddl": 10,      ← 10 张表的 DDL 已入库
#     "sql": 0,
#     "doc": 0
#   }
# }
```

> **重要**：`ddl` 的数量应等于 StarRocks 中的表数量。若为 0，检查 StarRocks 连接配置。

---

### 步骤 3：业务词典训练（业务关系 → ChromaDB）

> 这是提升"查日活""查昨日订单"等问句准确率最关键的一步。先根据自己的业务整理好词典，再批量提交。

**准备词典数据**（参考 `backend/data/glossary_example.json`，复制修改）：

```json
{
  "entries": [
    {
      "term": "日活",
      "table": "ads.ads_user_active_daily",
      "description": "日活跃用户数宽表。dt 为分区字段（日期），dau 字段存储当日活跃用户数（已聚合为 bigint）。查询时需带 dt 过滤条件以避免全表扫描。",
      "sample_sql": "SELECT dt, dau FROM ads.ads_user_active_daily WHERE dt = DATE_SUB(CURDATE(), INTERVAL 1 DAY)"
    }
  ]
}
```

**提交词典（替换 `entries` 为你的实际数据）：**

```bash
curl -X POST http://localhost:8000/api/lineage/training/glossary \
  -H "Content-Type: application/json" \
  -d @backend/data/glossary_example.json | python3 -m json.tool
```

**验证结果：**

```bash
curl http://localhost:8000/api/lineage/training/status | python3 -m json.tool
# 期望：doc 和 sql 的数量增加
# "doc": 5,   ← 5 条业务说明文档
# "sql": 5,   ← 5 条示例 SQL
```

**分批提交建议：**
- 优先录入访问频率最高的 5-10 个业务术语
- 每次修改后重新提交（ChromaDB 为追加写，不会覆盖旧条目；若需清空重训，删除 `backend/data/chroma` 目录后重启后端）

---

### 步骤 4（可选）：手动血缘补丁（ETL 关系 → SQLite）

> 适用于 DataX、Python 脚本等没有 SQL 文件的 ETL 流向。

**提交单条补丁：**

```bash
curl -X POST http://localhost:8000/api/lineage/patches \
  -H "Content-Type: application/json" \
  -d '{
    "source_table": "ods.ods_user_behavior_raw",
    "target_table": "dwd.dwd_user_behavior_clean",
    "description": "DataX 全量同步，每日凌晨 02:00 执行",
    "tool": "datax",
    "created_by": "admin"
  }' | python3 -m json.tool
```

**批量提交（参考 `backend/data/patches_example.json`）：**

```bash
# 注意：patches 接口每次只接受单条，需要循环提交
cat backend/data/patches_example.json | python3 -c "
import sys, json, subprocess
data = json.load(sys.stdin)
for p in data['patches']:
    cmd = ['curl', '-s', '-X', 'POST', 'http://localhost:8000/api/lineage/patches',
           '-H', 'Content-Type: application/json', '-d', json.dumps(p)]
    result = subprocess.run(cmd, capture_output=True, text=True)
    print(result.stdout)
"
```

**查看已有补丁：**

```bash
curl http://localhost:8000/api/lineage/patches | python3 -m json.tool

# 禁用某条补丁（不删除，保留记录）
curl -X PATCH "http://localhost:8000/api/lineage/patches/{patch_id}?active=false"

# 删除某条补丁
curl -X DELETE http://localhost:8000/api/lineage/patches/{patch_id}
```

---

### 步骤 5（可选）：SQL 脚本目录配置（血缘扫描）

1. 将已有的 StarRocks ETL SQL 脚本放入一个目录，Spark SQL 脚本放入另一个目录
2. 修改 `backend/.env`（或 `backend/config.py`）：

```bash
# backend/.env 中新增（若没有则添加）
BIGDATA_REALTIME_DIR=/你的路径/starrocks_sql
BIGDATA_BATCH_DIR=/你的路径/spark_sql
```

3. 重启后端，访问：

```bash
# 触发扫描（使用缓存）
curl http://localhost:8000/api/lineage/scan | python3 -m json.tool

# 强制重新扫描（清缓存）
curl "http://localhost:8000/api/lineage/scan?force=true" | python3 -m json.tool

# 查看指定表的血缘图
curl http://localhost:8000/api/lineage/table/ads.ads_user_active_daily | python3 -m json.tool
```

**SQL 脚本文件格式要求：**
- 编码：UTF-8
- 后缀：`.sql`
- 内容：标准的 `INSERT INTO ... SELECT ...` 或 `CREATE TABLE ... AS SELECT ...` 语句
- StarRocks 方言可被正确解析（已配置 `sqlglot` 的 `starrocks` 方言）

---

### 步骤 6（可选）：UDF 映射配置

编辑 `backend/data/udf_mappings.yaml`，添加自定义 UDF：

```yaml
mappings:
  # 已内置：bitmap_count, bitmap_union, hll_union_agg, ndv 等
  # 新增自定义 UDF：
  - function_name: "my_hash_user"
    depends_columns: [0]
    description: "用户 ID 哈希脱敏，第 1 个参数是 user_id 列"

  - function_name: "calc_ltv"
    depends_columns: [0, 1, 2]
    description: "计算 LTV，第 1、2、3 个参数均为来源列"
```

修改后**无需重启**，系统下次解析列级血缘时自动加载（首次加载后缓存在内存中）。

---

## 四、数据与训练汇总表

| 准备内容 | 放入哪个库 | 如何操作 | 作用 |
|----------|------------|----------|------|
| StarRocks 表结构（DDL） | ChromaDB | 前端「同步 Schema 训练」或 `POST /api/lineage/training/auto-ddl` | Text-to-SQL 知道有哪些表/列 |
| 业务术语 + 表 + 说明 + 示例 SQL | ChromaDB | `POST /api/lineage/training/glossary` | 提升"日活""昨日订单"等问句准确率 |
| 无 SQL 的 ETL 表级关系 | SQLite（lineage_patches） | `POST /api/lineage/patches` | 血缘图中显示补丁边 |
| 已有 SQL 脚本文件 | 磁盘目录（不写入库） | 配置 `bigdata_*_dir` 指向目录 | 血缘扫描解析表/列依赖 |
| UDF 依赖列 | 本地 YAML 文件 | 编辑 `backend/data/udf_mappings.yaml` | 列级血缘中 UDF 来源列解析 |

---

## 五、常见问题

### Q1：前端点击"同步 Schema 训练"后一直显示"训练中"

- 检查 `backend/.env` 中 StarRocks 连接信息是否正确
- 查看后端终端日志，确认 `get_all_ddls` 是否报错
- 若 ChromaDB 损坏，删除 `backend/data/chroma` 目录后重启后端再重试

### Q2：训练完成但问句生成的 SQL 仍然不准确

原因通常是业务词典（步骤 3）没有覆盖到该业务术语。解决方案：

1. 查看当前训练数据量：`GET /api/lineage/training/status`
2. 针对问不准的业务词，补充词典条目并重新提交 `POST /api/lineage/training/glossary`
3. 在 `sample_sql` 中提供一条标准答案 SQL，效果最显著

### Q3：ChromaDB 报错"Nothing found on disk"

```bash
# 完全清空并重新训练
rm -rf backend/data/chroma
# 重启后端，再点击"同步 Schema 训练"
bash start.sh
```

### Q4：如何查看 ChromaDB 中当前有多少条训练数据？

```bash
curl http://localhost:8000/api/lineage/training/status | python3 -m json.tool
# 返回：
# {
#   "training_data": {
#     "total": 30,
#     "ddl": 10,   ← DDL 条数（张表）
#     "sql": 10,   ← 示例 SQL 对数
#     "doc": 10    ← 业务文档条数
#   }
# }
```

### Q5：业务词典提交后如何更新某条术语的描述？

ChromaDB 只支持追加，不支持按 term 更新。如需更新：

1. 删除 `backend/data/chroma` 目录
2. 重启后端
3. 先重新执行"同步 Schema 训练"（步骤 2）
4. 再提交修改后的完整词典（步骤 3）

### Q6：血缘图中看不到某张表的上下游

依次检查：

1. 表是否在配置的 SQL 目录中有对应的 ETL SQL 脚本
2. 是否需要添加手动血缘补丁（步骤 4）
3. 调用 `GET /api/lineage/neighbors/{表名}?depth=2` 查看近邻关系

---

## 六、训练数据的维护建议

| 场景 | 建议操作 |
|------|----------|
| StarRocks 新增或修改了表结构 | 重新点击"同步 Schema 训练"覆盖旧 DDL |
| 某个业务术语问不准 | 追加该术语的词典条目（含 `sample_sql`） |
| AI 生成了错误 SQL 但被接受执行了 | 在 ChromaDB 中该错误 SQL 可能已被自学习保存；建议定期重建知识库 |
| 有新的 ETL 脚本文件 | 把 SQL 文件放入对应目录后调用 `GET /api/lineage/scan?force=true` 刷新缓存 |
| 有新的 DataX/Python 等无 SQL 血缘 | 调用 `POST /api/lineage/patches` 补录 |
