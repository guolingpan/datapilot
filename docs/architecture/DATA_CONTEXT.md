# Governed Data Context

## Why Schema Is Not Enough

Schema 只描述字段和类型，无法回答“新增用户”的业务定义、收入是否净额、默认时间口径、哪些表已废弃、某指标能按什么维度拆解。仅依赖 Schema 的 NL2SQL 会把结构正确误当成业务正确。

## Context Model

### Metadata

表级信息包含名称、展示名、主题域、描述、粒度、负责人、新鲜度、分区列、废弃状态和标签；字段级信息包含展示名、类型、业务含义、敏感标识和枚举。

### Metric

指标包含名称、定义、公式、来源表、可用维度、时间粒度、过滤规则、负责人、状态，以及最小时间语义：`timezone`、`default_comparison`、`freshness`、`date_column`。

### Glossary

词汇表把业务术语和别名映射到字段、指标与规则。例如“新用户”不能由模型临时猜测，而应解析到已治理定义。

### Business Rules

记录排除内部用户、有效订单状态、币种折算、平台枚举等可验证规则。规则进入生成上下文并作为校验证据。

### Lineage

保存表级/字段级上下游和影响关系，用于表选择、解释指标来源和影响分析。离线快照不代表实时任务状态。

### SQL Examples

保存已验证的查询模式，作为生成参考而不是直接执行模板。例子同样受可信度和废弃状态约束。

## Retrieval and Ranking

`DataContextService` 调用各 Repository，`ContextBuilder` 合并结果，`EvidenceRanker` 按问题相关性、证据类型与可信度排序。可信度遵循：`trusted > verified > generated`；`deprecated` 默认排除。

输出统一包含 tables、columns、metrics、business_rules、lineage、sql_examples 和 glossary。调用方不应绕过该入口自行拼装企业语义。

## Consumers

- NL2SQL：识别指标、候选表、字段、过滤规则和例子。
- Expert Mode：通过 `search_metric`、`search_metadata`、`search_glossary`、`get_lineage` 等 Governed Tools 获取证据。
- Analysis：从 Metric Context 构造受治理查询，读取日期列、时区、默认对比和新鲜度。

## Governance

治理资产必须可追溯到人工定义、正式 SQL 或已验证运行。AI 生成内容只能标记为 `generated`，不能自动提升为 trusted。敏感字段应在 Context 输出前裁剪。

## Known Limitations

- 当前资产主要来自本地快照，可能落后于生产环境。
- 部分字段描述与枚举仍需业务负责人确认。
- 可信度目前是静态治理属性，尚未对接审批流。
- 向量召回不是最终真相；表、字段和指标仍需确定性校验。
