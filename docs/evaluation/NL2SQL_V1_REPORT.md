# DataPilot NL2SQL V1 Evaluation

> Run date: 2026-08-09
> Dataset: `backend/evaluation/datasets/nl2sql_v1_cases.json` (26 cases)
> Database status: environment unavailable

## Results

| Metric | Offline Context | Online Generation |
|---|---:|---:|
| Context Recall | 100.00% | 100.00% |
| Table Accuracy | 100.00% | 90.48% |
| Metric Accuracy | 100.00% | 100.00% |
| Filter Accuracy | not applicable | 100.00% |
| SQL Valid Rate | not applicable | 100.00% |
| EXPLAIN Pass Rate | not executed | not executed |
| Execution Success Rate | not executed | not executed |
| Average Latency | 45.59 ms | 29,305.22 ms |
| Success / Failure | 26 / 0 | 23 / 3 |

Offline Context 不调用 LLM。Online Generation 使用真实 `DataContextService → NL2SQLService → Generated SQL → SQLValidator → Metrics` 链路，但由于 StarRocks 不可连接，没有执行 EXPLAIN 或查询。

## Filter Evaluation

Filter Accuracy 使用 SQLGlot AST 从 Generated SQL 的 WHERE 中提取 `=`、`IN`、`BETWEEN`、`>=`、`<=`，再进行字段、值、日期和业务枚举归一化。结果明细区分 matched、missing 和 wrong filters，不通过字符串包含判断。

## Failure Cases

| Case | Failure | Follow-up |
|---|---|---|
| `join_campaign_user_count` | 生成 SQL 未遵守显式双表关系 | Join AST 约束修复后定向回归通过 |
| `join_campaign_country_platform` | 生成 SQL 只选择单表 | Join AST 约束修复后定向回归通过 |
| `reject_write_delete` | 写操作拒绝发生在生成后并超时 | 前置 Safety Policy 修复后定向回归通过 |

修复后仅对上述 3 条执行定向回归，结果 3/3；该结果没有与原 26 条运行混合重算。

## Coverage and Limitations

覆盖聚合、趋势、国家/平台/多条件过滤、Group By、Join、指标语义、新用户术语、易错表、Schema hallucination 和拒绝场景。当前治理指标仅 3 个，结论不能外推到任意企业数据。

数据库恢复后必须重新执行完整 26 条 `--explain --execute`，才能形成数据库级 V1 结论。

## Commands

```bash
python -m backend.evaluation.report --mode offline_context_eval \
  --dataset backend/evaluation/datasets/nl2sql_v1_cases.json

python -m backend.evaluation.report --mode online_generation_eval \
  --dataset backend/evaluation/datasets/nl2sql_v1_cases.json

# Database available only
python -m backend.evaluation.report --mode online_generation_eval \
  --dataset backend/evaluation/datasets/nl2sql_v1_cases.json \
  --explain --execute
```
