# DataPilot Expert Evaluation

> Historical fixture run detail. The V1 release summary is maintained in [EXPERT_V1_REPORT.md](EXPERT_V1_REPORT.md).

> 执行日期：2026-08-09
> 模式：`replay_workflow_eval`
> 数据集：`backend/evaluation/datasets/expert_cases.json`

## 结果

| 指标 | 结果 |
| --- | ---: |
| Cases | 6 |
| Plan Completeness | 100% |
| Tool Selection Correctness | 100% |
| Evidence Coverage | 100% |
| Insight Groundedness | 100% |
| Task Completion | 100% |
| Average Tool Calls | 5.33 |
| Average Local Latency | 0.21 ms |
| Success / Failure | 6 / 0 |

## 覆盖场景

1. 收入下降的 country → platform → channel 动态下钻。
2. country 稳定时的有限 Replan。
3. 指标未治理 channel 时停止下钻并保留待确认项。
4. 未识别到治理指标时拒绝继续查询。
5. 指标实际上涨时拒绝支持“下降”前提。
6. 达到执行预算时返回已有证据。

## 结果边界

这不是线上效果分数。Replay 模式执行真实的 `ExpertDataAgent`、受治理工具路由、贡献计算、动态目标选择、Replan、预算控制和 Evidence Chain，但使用确定性的回放结果，不调用外部 LLM，也不连接 StarRocks。

因此以下指标当前为 **N/A**：

- DeepAgents 在线 Planning 质量。
- 真实 StarRocks EXPLAIN 成功率。
- 真实查询执行成功率。
- 端到端线上延迟和模型成本。

正式数据连接可用后，应使用相同数据集增加 `online_expert_eval`，不能用本报告的 100% 替代线上结果。

## 运行方式

```bash
conda run -n datapilot python -m backend.evaluation.expert_report
```
