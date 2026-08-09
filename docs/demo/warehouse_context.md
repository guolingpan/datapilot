# Demo: Understand a Governed Metric

## Scenario

**Question:** 新增用户收入这个指标是怎么计算的？依赖哪些表？

## Product Flow

1. Intent Router 识别为数据资产/指标问题。
2. Data Context 检索 Metric、Metadata、Glossary 和 Business Rules。
3. Metric 返回定义、公式、来源表、维度、时间口径、新鲜度和负责人。
4. Lineage Service 返回直接/完整上游。
5. Impact Analysis 返回字段或指标变更的下游影响。

## UI Contract

- 指标卡：名称、定义、公式、状态、owner。
- 语义卡：新用户定义、别名、排除规则、枚举。
- 数据资产：来源表、粒度、日期列、支持维度。
- 血缘图：默认聚焦直接上下游，可展开完整关系。
- 影响分析：受影响表、指标和消费方。
- 证据状态：trusted / verified / generated / deprecated。

## Expected Response Shape

```json
{
  "metric": "new_user_revenue",
  "definition": "from governed metric context",
  "formula": "from governed metric context",
  "source_tables": [],
  "business_rules": [],
  "lineage": [],
  "impact": [],
  "unresolved": []
}
```

具体定义和表名必须来自当前治理资产；缺失项显示“⚠️ 待确认”，不得根据字段名补写口径。

## Offline Status

该场景可使用本地持久化 Context 和 Lineage 运行。离线结果代表已加载快照，不代表生产数据新鲜度。
