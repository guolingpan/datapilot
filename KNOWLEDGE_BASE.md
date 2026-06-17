# 知识库体系规划

> 本文档描述 NL2SQL 助手的知识库组织方式、各类数据的准备规范，以及训练方法。  
> 整理好文件后按本文档训练，AI 对表结构、数据链路、业务规范的理解会大幅提升。

---

## 一、目录结构

```
backend/data/
│
├── ddl/                              # 建表语句（P0 优先级，最重要）
│   ├── starrocks_realtime/           # SR 实时数仓（含视图）
│   │   ├── ods_order.sql
│   │   ├── dwd_order_detail.sql
│   │   └── v_realtime_sales.sql      # 视图用 CREATE VIEW 语法
│   ├── starrocks_offline_biz/        # SR 离线业务库
│   │   ├── ads_sales_daily.sql
│   │   └── ...
│   └── hive_offline/                 # Hive 离线数仓
│       ├── ods_hive_order.sql
│       └── ...
│
├── scheduler/
│   └── dolphinscheduler.json         # DS 工作流/任务依赖信息
│
├── streaming/
│   └── streampark_jobs.json          # Flink 实时任务信息
│
├── docs/                             # 文字文档（架构/规范/流程）
│   ├── dw_architecture.md            # 数仓整体运行逻辑
│   ├── modeling_spec.md              # 建模规范
│   ├── requirement_process.md        # 需求承接流程
│   └── glossary.json                 # 业务词典
│
└── all_ddls.json                     # 合并产物（脚本自动生成，勿手动编辑）
```

---

## 二、各类文件的准备规范

### 2.1 DDL 文件（每张表/视图一个 .sql 文件）

头部注释是重点，AI 理解表用途全靠这里：

```sql
-- table: dwd_order_detail
-- layer: DWD
-- engine: StarRocks
-- description: 订单明细宽表，每行一个商品，T+0 刷新
-- refresh: 每10分钟，由 DS 任务 dwd_order_refresh 驱动
-- source: ods_order, ods_order_item, dim_product
-- owner: 数仓团队
CREATE TABLE dwd_order_detail (
  order_id   BIGINT       COMMENT '订单ID',
  item_id    BIGINT       COMMENT '商品ID',
  amount     DECIMAL(18,2) COMMENT '商品金额',
  dt         DATE         COMMENT '业务日期'
) ENGINE=OLAP
  DUPLICATE KEY(order_id)
  PARTITION BY RANGE(dt) (...)
  DISTRIBUTED BY HASH(order_id) BUCKETS 32;
```

**注释字段说明：**

| 字段 | 说明 | 是否必填 |
|------|------|---------|
| `table` | 表名（与文件名一致） | 必填 |
| `layer` | 数仓层次：ODS / DWD / DWS / ADS / DIM | 必填 |
| `engine` | StarRocks / Hive | 必填 |
| `description` | 表的业务含义，一句话说清楚 | 必填 |
| `refresh` | 刷新频率和触发方式 | 建议填 |
| `source` | 上游表名（逗号分隔） | 建议填 |
| `owner` | 负责团队/人员 | 可选 |

**视图文件示例（starrocks_realtime/v_realtime_sales.sql）：**

```sql
-- table: v_realtime_sales
-- layer: ADS
-- engine: StarRocks
-- description: 实时销售汇总视图，供大屏直接查询，延迟 < 30s
-- source: dwd_order_detail
CREATE VIEW v_realtime_sales AS
SELECT
  dt,
  SUM(amount) AS total_amount,
  COUNT(DISTINCT order_id) AS order_cnt
FROM dwd_order_detail
GROUP BY dt;
```

---

### 2.2 DolphinScheduler 工作流（scheduler/dolphinscheduler.json）

描述任务依赖关系，帮助 AI 回答"这张表什么时候更新、依赖哪些任务"：

```json
[
  {
    "workflow": "dwd_order_daily",
    "schedule": "每天 02:00",
    "description": "Hive 离线订单宽表 ETL，T+1 生成 dwd_order_detail_hive",
    "tasks": [
      {
        "name": "extract_ods",
        "type": "SHELL",
        "depends_on": [],
        "output_tables": ["ods_order_hive"],
        "description": "从 MySQL 抽取原始订单到 Hive ODS"
      },
      {
        "name": "build_dwd",
        "type": "SPARK_SQL",
        "depends_on": ["extract_ods"],
        "input_tables": ["ods_order_hive", "dim_product"],
        "output_tables": ["dwd_order_detail_hive"],
        "description": "关联维表，生成订单明细宽表"
      }
    ]
  },
  {
    "workflow": "ads_sales_refresh",
    "schedule": "每小时整点",
    "description": "刷新销售汇总 ADS，依赖 DWD 就绪",
    "tasks": [
      {
        "name": "refresh_ads",
        "type": "STARROCKS_SQL",
        "depends_on": ["dwd_order_daily"],
        "input_tables": ["dwd_order_detail_hive"],
        "output_tables": ["ads_sales_daily"],
        "description": "按天汇总销售额、订单量写入 SR ADS"
      }
    ]
  }
]
```

---

### 2.3 Flink 实时任务（streaming/streampark_jobs.json）

描述实时链路，帮助 AI 回答"实时数据从哪里来、延迟多少"：

```json
[
  {
    "job_name": "realtime_order_sync",
    "description": "消费 Kafka topic order_events，实时写入 SR ods_order",
    "source": "Kafka: order_events",
    "sink": "StarRocks: ods_order",
    "checkpointing": "30s",
    "parallelism": 4,
    "latency": "< 5s",
    "logic": "解析 JSON → 过滤已取消订单 → upsert 到 SR",
    "alert": "延迟 > 30s 触发钉钉告警"
  },
  {
    "job_name": "realtime_inventory_sync",
    "description": "实时同步库存变更到 SR，供实时大屏展示",
    "source": "Kafka: inventory_change",
    "sink": "StarRocks: ods_inventory",
    "checkpointing": "10s",
    "parallelism": 2,
    "latency": "< 3s",
    "logic": "幂等更新库存数量，去重处理"
  }
]
```

---

### 2.4 数仓架构文档（docs/dw_architecture.md）

写成问答友好的格式，AI 可以直接摘引：

```markdown
# 数仓整体运行逻辑

## 数据链路

**实时链路（T+0）**
业务系统 → MySQL Binlog → Kafka → Flink(StreamPark) → StarRocks 实时层

**离线链路（T+1）**
业务系统 → DolphinScheduler → Hive 离线层 → StarRocks 离线 ADS

## 分层说明

| 层次 | 存储引擎 | 刷新频率 | 定位 |
|------|---------|---------|------|
| ODS | SR + Hive | 实时 / T+1 | 原始数据，保持源系统原貌，不做业务清洗 |
| DWD | SR + Hive | 10min / T+1 | 明细宽表，字段标准化，关联维表 |
| DWS | SR | 1小时 | 轻度聚合，按主题域汇总 |
| ADS | SR | 按业务需求 | 面向报表/接口，高度定制 |
| DIM | SR | T+1 或按需 | 维度表，缓慢变化，SCD Type 2 |

## 实时与离线数据一致性

- 当天数据：以 SR 实时层为准（Flink 写入，延迟 < 5s）
- 历史数据（T-1 之前）：以 Hive 跑批结果为准
- T+3 后两者数据应完全一致，如有偏差以 Hive 为准并触发修复流程

## 关键依赖组件

| 组件 | 用途 |
|------|------|
| Kafka | 实时数据总线，解耦业务系统与数仓 |
| Flink(StreamPark) | 实时 ETL，Binlog 消费、清洗、写 SR |
| DolphinScheduler | 离线调度，管理 Hive/SR 批处理任务依赖 |
| StarRocks | 统一 OLAP 引擎，实时+离线查询 |
| Hive | 离线数据湖，海量历史数据存储 |
```

---

### 2.5 建模规范（docs/modeling_spec.md）

```markdown
# 数仓建模规范

## 命名规范

| 层次 | 格式 | 示例 |
|------|------|------|
| ODS | ods_{source}_{entity} | ods_mysql_order |
| DWD | dwd_{domain}_{entity}_{granularity} | dwd_trade_order_detail |
| DWS | dws_{domain}_{subject}_{period} | dws_trade_seller_1d |
| ADS | ads_{report_name} | ads_gm_daily_report |
| DIM | dim_{entity} | dim_product |

**domain 取值：** trade（交易）/ user（用户）/ product（商品）/ inventory（库存）/ finance（财务）

## 字段规范

- 所有 DWD/DWS Hive 表必须有 `dt STRING` 分区字段
- SR 表按 `dt` RANGE 分区 + 业务主键 HASH 分桶
- 时间字段统一用 `_time` 后缀（DATETIME），日期用 `_date` 后缀（DATE）
- 金额字段统一 DECIMAL(18, 2)，单位：元
- 状态字段用 `_status`，枚举值在字段 COMMENT 中列出

## 分层规则

- ODS 层：不允许任何业务逻辑，保持原始数据
- DWD 层：允许字段清洗、关联维表，不允许聚合
- DWS 层：按主题域轻度聚合，粒度到"人/天/品类"
- ADS 层：高度定制，直接服务报表，不允许直接读 ODS

## 禁止事项

- ADS 层不允许直接 JOIN ODS，必须经过 DWD/DWS
- 不允许在 ODS 做 JOIN 或聚合
- 生产表不允许使用 SELECT *，必须列出字段
- Hive 分区表不允许全表扫描，查询必须带 dt 过滤条件
```

---

### 2.6 需求承接流程（docs/requirement_process.md）

```markdown
# 数据需求承接流程

## 标准步骤

### 第一步：需求评审
- 明确指标口径（分子分母、过滤条件、去重逻辑）
- 明确时效要求：T+0 实时 / T+1 离线 / 准实时（5min）
- 明确使用方：BI 报表 / 接口调用 / 运营自助查询
- 明确数据量级，评估存储和查询性能

### 第二步：数据调研
- 确认源表是否存在，字段是否覆盖需求
- 评估数据质量：NULL 率、重复率、时效性
- 确认是否需要新增数据采集（Binlog / 埋点 / 接口同步）

### 第三步：模型设计
- 判断是新建表还是复用现有表（优先复用）
- 确定放哪一层（参考分层规则）
- 评估对下游的影响范围
- 输出模型设计文档，含字段说明、刷新逻辑、数据来源

### 第四步：开发
- SQL 开发 → 本地验证 → 提交代码审查
- DS 任务配置 → 配置依赖关系和告警
- 与业务方联调，核对数据口径

### 第五步：上线
- 数据校验：行数、NULL 率、与业务系统对比（误差 < 0.1%）
- 灰度发布：先在测试环境验证，再切生产
- 文档更新：更新数仓元数据，通知下游使用方

## 关键决策点

| 场景 | 推荐方案 |
|------|---------|
| 延迟要求 < 1分钟 | Flink 实时链路 → SR |
| 延迟要求 T+1，数据量大 | Hive 批处理 + DS 调度 |
| 服务接口 QPS > 100 | 结果预计算写 SR 或 Redis |
| 临时查询/探索 | 直接查 DWD/DWS，不新建 ADS |
| 指标有争议 | 先对齐口径文档，再开发 |
```

---

### 2.7 业务词典（docs/glossary.json）

```json
[
  {
    "term": "GMV",
    "table": "ads_gm_daily_report",
    "description": "成交总额，含已支付订单的商品金额之和，不含运费，不含已退款金额",
    "sample_sql": "SELECT SUM(amount) FROM dwd_order_detail WHERE status = 'PAID' AND dt = '${dt}'"
  },
  {
    "term": "UV",
    "table": "dws_user_active_1d",
    "description": "独立访客数，按 user_id 去重，当天有任意行为即计入",
    "sample_sql": "SELECT COUNT(DISTINCT user_id) FROM dws_user_active_1d WHERE dt = '${dt}'"
  }
]
```

---

## 三、训练方法

### 3.1 训练优先级

| 优先级 | 类型 | 文件位置 | 影响 |
|--------|------|---------|------|
| P0 | DDL（含注释） | `data/ddl/**/*.sql` | SQL 生成准确率（最核心） |
| P1 | 数仓架构文档 | `data/docs/dw_architecture.md` | 回答"数据从哪来/多久更新" |
| P2 | DS 工作流 | `data/scheduler/*.json` | 解释任务依赖和刷新时机 |
| P3 | 建模规范 | `data/docs/modeling_spec.md` | 辅助建表、字段规范问题 |
| P4 | Flink 任务 | `data/streaming/*.json` | 解释实时链路 |
| P5 | 需求流程 | `data/docs/requirement_process.md` | 辅助需求评估 |

---

### 3.2 DDL 训练（合并 + 调用接口）

**第一步：合并所有 DDL 到 all_ddls.json**

```bash
python scripts/merge_ddls.py
```

如果脚本不存在，临时用 Python 命令：

```bash
python3 -c "
import json, glob, os
result = {}
for f in sorted(glob.glob('backend/data/ddl/**/*.sql', recursive=True)):
    table = os.path.splitext(os.path.basename(f))[0]
    result[table] = open(f).read()
json.dump(result, open('backend/data/all_ddls.json', 'w'), ensure_ascii=False, indent=2)
print(f'合并完成，共 {len(result)} 张表/视图')
"
```

**第二步：触发训练**

```bash
curl -X POST http://localhost:8000/api/lineage/training/auto-ddl
```

训练结果可在前端血缘图谱左下角知识库卡片中查看（DDL 数量变化）。

---

### 3.3 文档训练（调度/Flink/架构文档）

```bash
python3 scripts/train_docs.py
```

如果脚本不存在，手动训练：

```bash
# 训练 DS 工作流
python3 -c "
import requests, json
items = json.load(open('backend/data/scheduler/dolphinscheduler.json'))
for item in items:
    content = f'DS工作流 {item[\"workflow\"]}：{item[\"description\"]}\n'
    content += f'调度时间：{item[\"schedule\"]}\n'
    for t in item.get('tasks', []):
        content += f'任务 {t[\"name\"]}（{t[\"type\"]}）：{t[\"description\"]}，输出表：{t.get(\"output_tables\", [])}\n'
    r = requests.post('http://localhost:8000/api/learn/doc', json={'documentation': content})
    print(r.json())
"

# 训练 Flink 任务
python3 -c "
import requests, json
jobs = json.load(open('backend/data/streaming/streampark_jobs.json'))
for job in jobs:
    content = f'Flink实时任务 {job[\"job_name\"]}：{job[\"description\"]}\n'
    content += f'数据源：{job[\"source\"]}，目标：{job[\"sink\"]}，延迟：{job.get(\"latency\", \"未知\")}\n'
    content += f'处理逻辑：{job.get(\"logic\", \"\")}'
    r = requests.post('http://localhost:8000/api/learn/doc', json={'documentation': content})
    print(r.json())
"

# 训练 Markdown 文档
python3 -c "
import requests, os
docs_dir = 'backend/data/docs'
for fname in os.listdir(docs_dir):
    if fname.endswith('.md'):
        content = open(f'{docs_dir}/{fname}').read()
        r = requests.post('http://localhost:8000/api/learn/doc', json={'documentation': content})
        print(f'{fname}: {r.json()}')
"
```

---

### 3.4 训练效果验证

训练完成后，在前端聊天框测试以下问题，验证效果：

```
# 验证 DDL 知识（应能生成准确 SQL）
查询最近7天每天的 GMV 汇总

# 验证架构知识（应能解释链路）
订单实时数据是怎么进到数仓的？

# 验证调度知识（应能回答时效）
dwd_order_detail_hive 什么时候会更新？

# 验证规范知识（应能给出建议）
我要新建一个商品维度表，应该怎么命名？放在哪一层？
```

---

## 四、内容准备清单

整理文件时，对照以下清单逐项完成：

### DDL 文件
- [ ] StarRocks 实时数仓：ODS 层表（含头部注释）
- [ ] StarRocks 实时数仓：DWD 层表
- [ ] StarRocks 实时数仓：DWS 层表
- [ ] StarRocks 实时数仓：ADS 层表
- [ ] StarRocks 实时数仓：视图（CREATE VIEW）
- [ ] StarRocks 离线业务库：所有建表语句
- [ ] Hive 离线数仓：ODS 层
- [ ] Hive 离线数仓：DWD 层
- [ ] Hive 离线数仓：DWS 层

### 调度 & 实时
- [ ] DolphinScheduler：主要工作流 JSON（含任务依赖）
- [ ] StreamPark：主要 Flink 任务 JSON

### 文档
- [ ] 数仓整体运行逻辑（参考 2.4 节模板）
- [ ] 建模规范（参考 2.5 节模板）
- [ ] 需求承接流程（参考 2.6 节模板）
- [ ] 业务词典：核心指标定义（GMV、UV、DAU 等）

---

## 五、注意事项

1. **DDL 注释质量 > 数量**：10 张有详细注释的表，比 100 张无注释的表效果好得多。优先把核心宽表（DWD/ADS）的注释补充完整。

2. **不要上传密码/密钥**：DDL 文件中如有连接串或密码信息，训练前先清除。

3. **分批训练**：DDL 超过 200 张时，建议分批训练（每批 50 张），避免超时。

4. **定期重训**：表结构变更后，修改对应 .sql 文件，重新执行 `auto-ddl` 接口即可增量更新（Chroma 会自动去重）。

5. **视图必须训练**：视图是 AI 最常被问到的对象，必须包含在 DDL 训练中。
