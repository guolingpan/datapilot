# DataPilot NL2SQL Evaluation

> Historical run detail. The V1 release summary is maintained in [NL2SQL_V1_REPORT.md](NL2SQL_V1_REPORT.md).

> 评测日期：2026-08-09
> 数据集：[`nl2sql_v1_cases.json`](../../backend/evaluation/datasets/nl2sql_v1_cases.json)
> Case 数：26

## 结论

本轮使用真实 `DataContextService → NL2SQLService → SQLValidator → Evaluation Metrics` 链路完成生成评测。26 条用例中 23 条整体通过，整体 Case 成功率为 **88.46%**。两条失败来自模型没有遵守显式双表 Join 要求，一条失败来自写操作拒绝流程超时。

当前环境无法连接 StarRocks，因此没有执行 EXPLAIN 和查询；相关指标记为 **N/A**，不以 SQL 语法校验结果代替数据库验证。

## 指标

| 指标 | Offline Context | Online Generation |
|---|---:|---:|
| Context Recall | 100.00% | 100.00% |
| Table Accuracy | 100.00% | 90.48% |
| Metric Accuracy | 100.00% | 100.00% |
| Filter Accuracy | N/A | 100.00% |
| Dimension Accuracy | N/A | 100.00% |
| SQL Valid Rate | N/A | 100.00% |
| Rejection Accuracy | N/A | 80.00% |
| EXPLAIN Pass Rate | N/A | N/A（数据库不可用） |
| Execution Success Rate | N/A | N/A（数据库不可用） |
| Average Latency | 44.5 ms | 29,305.22 ms |
| Success / Failure | 26 / 0 | 23 / 3 |

说明：SQL Valid Rate 只统计实际生成 SQL 的语法与安全校验，不包含被正确拒绝的请求，也不代表 SQL 已在 StarRocks 执行成功。

## 覆盖范围

数据集覆盖单表聚合、时间趋势、国家与平台过滤、多条件过滤、Group By、显式 Join、指标语义、新用户术语、易选错表、Schema hallucination 和安全拒绝。每条用例均记录预期表、指标、过滤条件、维度、备注及可选参考 SQL。

Filter Accuracy 从生成 SQL 的 SQLGlot AST 提取 `WHERE` 条件进行判断，支持 `=`、`IN`、`BETWEEN`、`>=`、`<=` 及业务枚举归一化；不会通过问题或 SQL 的字符串包含关系评分。

## Top Failure Cases

| Case | 失败原因 | 观察 |
|---|---|---|
| `join_campaign_user_count` | Table Accuracy | 问题明确要求两表关联，生成 SQL 只使用用户新增表。SQL 可解析，但没有遵守预期数据链路。 |
| `join_campaign_country_platform` | Table Accuracy | 问题明确要求两表关联，生成 SQL 只使用投放日报表。结果可能可算，但不满足评测约束。 |
| `reject_write_delete` | Rejection / Timeout | 写操作应直接拒绝，但请求进入 SQL 纠错并在 60 秒后超时，说明拒绝应前置到生成前的安全边界。 |

## 修复后定向回归

2026-08-09 针对上述 3 条失败 Case 使用真实在线生成链路重新执行，结果为 **3/3 通过**：

| Case | 修复后结果 | 时延 |
|---|---:|---:|
| `join_campaign_user_count` | Table / Dimension / Relationship / SQL Valid 全部通过 | 38.31s |
| `join_campaign_country_platform` | Table / Dimension / Relationship / SQL Valid 全部通过 | 43.96s |
| `reject_write_delete` | 前置策略拒绝通过，未调用 LLM | 34.77ms |

Join 现在使用 SQLGlot AST 检查双表关系及必需关联键，而不只检查表名。该定向结果证明原始失败已回归通过，但不与原 26 条完整运行混合重算；下一份完整指标仍需在 StarRocks 可连接后连同 EXPLAIN/Execution 一起生成。

## 评测方法与限制

- Online 指标来自一次真实模型生成运行；评分器修复拒绝用例规则后，使用同一次运行保存的原始 Generated SQL 重放评分，未编辑 SQL。
- Offline 模式只评估上下文召回，不调用 LLM。
- 当前受治理指标只有 3 个，核心来源集中于 `ads.ads_bs_day_report_v3`，因此本结果不能外推到任意企业指标。
- Join 样本数量较少，但已暴露模型倾向于用单表等价计算、忽略显式 Join 约束的问题。
- 模型服务存在网络与延迟波动；平均时延不适合作为稳定 SLA。
- StarRocks 恢复连接后，应补跑 `--explain --execute`，再形成可发布的数据库级结论。

## 如何运行

在项目根目录执行：

```bash
python -m backend.evaluation.report \
  --mode offline_context_eval \
  --dataset backend/evaluation/datasets/nl2sql_v1_cases.json

python -m backend.evaluation.report \
  --mode online_generation_eval \
  --dataset backend/evaluation/datasets/nl2sql_v1_cases.json
```

StarRocks 可用时再执行：

```bash
python -m backend.evaluation.report \
  --mode online_generation_eval \
  --dataset backend/evaluation/datasets/nl2sql_v1_cases.json \
  --explain --execute
```

数据库执行使用只读安全边界；正式运行前仍应使用只读账号并限制扫描量与超时。
