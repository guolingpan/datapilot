# DataPilot Expert V1 Evaluation

> Run date: 2026-08-09
> Mode: fixture/replay workflow
> Cases: 6
> Database status: environment unavailable

## Results

| Metric | Result |
|---|---:|
| Plan Completeness | 100% |
| Tool Selection Correctness | 100% |
| Evidence Coverage | 100% |
| Groundedness | 100% |
| Task Completion | 100% |
| Average Steps | 5.33 |
| Average Tool Calls | 5.33 |
| Average Fixture Latency | 0.20 ms |
| Success / Failure | 6 / 0 |

每条 Case 的真实 `steps_used` 为：`7, 7, 6, 1, 7, 4`。平均值由 Evaluator 直接汇总 `ExpertResult.steps_used`，不使用 Tool Calls 代替。

## Execution Meaning

Fixture 模式运行真实 `ExpertDataAgent` Controller、Governed Tool 路由、确定性贡献计算、动态选择、有限 Replan、预算控制和 Evidence Chain。它不调用外部 LLM，也不连接 StarRocks。

因此以下项目为 `not executed`：

- DeepAgents 在线 Planning 质量。
- StarRocks EXPLAIN 与查询成功率。
- 端到端在线延迟与模型成本。

## Cases

1. 收入下降的 country → platform → channel 动态下钻。
2. country 稳定时的有限 Replan。
3. 未治理 channel 时停止下钻并保留待确认项。
4. 未识别治理指标时拒绝查询。
5. 指标实际上涨时拒绝支持错误前提。
6. 达到执行预算时返回已有证据。

## Failure Cases

本次 Fixture 运行无失败。该事实不能替代在线 Failure Case；在线环境不可用，因此没有可报告的线上失败分布。

## Command

```bash
python -m backend.evaluation.expert_report
```

数据库恢复后需增加并执行 Online Expert runner，再独立报告 Plan、Tool、Evidence、Task Completion、Steps、Tool Calls、Latency 和失败原因。
