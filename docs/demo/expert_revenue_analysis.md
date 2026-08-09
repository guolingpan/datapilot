# Demo: Expert Revenue Investigation

## Scenario

**Question:** 为什么昨天收入下降？

## Expected Plan

1. 确认 Revenue Metric 定义、日期列、时区和默认对比。
2. 检查 freshness。
3. 查询昨日与前日总收入。
4. 按 country 拆解并计算贡献。
5. 选择下降贡献最大的 country。
6. 在该 country 下按 platform 拆解。
7. 如 Metric Context 支持 channel，再继续下钻。
8. 必要时检查 lineage/data quality。
9. 汇总 Evidence、Driver、建议和未确认项。

## Governed Execution

DeepAgents Planner 只产生高层计划。Expert Controller 管理 Todo、预算、工具、动态目标和 Evidence。查询只能通过 `query_metric`、`compare_period`、`drill_down` 等 Governed Tools，最终进入 Trusted NL2SQL LangGraph。

贡献率由 Python 确定性逻辑计算，LLM 不负责数值计算。若 country 结果平稳，可以执行一次受限 Replan；如果达到步骤、工具或超时预算，则输出现有证据和未完成项。

## UI Contract

- Analysis Plan：completed / active / pending。
- Tool Trace：工具名、状态、耗时和结果摘要。
- Evidence：总体变化、维度贡献、过滤条件和数据来源。
- Final Insight：summary、confidence、key drivers、anomalies、suggestions、unresolved questions。

## Current Status

Fixture Evaluation 已验证 country → selected platform → channel 的控制流程、预算和证据链，共 6/6 通过。Fixture 数值不代表真实业务数据。

当前数据库离线，真实查询应返回 `EXPERT_DATABASE_OFFLINE`。此外当前 Revenue Metric 没有已确认的 channel 维度，系统必须在 platform 后停止并将 channel 标记为待治理，不能猜测字段。
