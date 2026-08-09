# Expert Mode — Autonomous Data Investigation

## Positioning

Expert Mode 面向复杂、多步骤的数据调查，不是“更长 Prompt”，也不是完全自主的 AI 决策系统。用户必须显式选择 Expert；普通请求默认使用 Standard Mode。

| Mode | Characteristics | Best for |
|---|---|---|
| Standard | Fast、Deterministic、Low Cost、Single-purpose | 资产问答、血缘、简单 NL2SQL、单指标查询 |
| Expert | Planning、Todo、Tool Calling、Dynamic Investigation、Replan、Evidence Chain | 原因分析、异常调查、多层下钻 |

## Responsibilities

### DeepAgents

负责理解复杂目标并形成高层 Planning/Todo。在线时可以根据工具观察结果建议 Replan；它不持有数据库、Shell、文件删除、Task 子代理或 raw SQL 工具。

### Expert Controller

负责真正的执行治理：步骤状态、`max_steps`、`max_tool_calls`、超时、有限 Replan、工具权限、证据收集、确定性贡献计算和最终结构化输出。

### Governed Tools

第一版提供 metric、metadata、glossary、lineage、impact、freshness、NL2SQL、metric query、period comparison 和 drill-down 能力。工具有明确输入输出 Schema、trace 和返回裁剪，不暴露不必要的敏感明细。

## Investigation Flow

```text
Goal → Plan → Todo → Governed Tool → Observe
                           ↑            ↓
                      bounded Replan ← Evidence enough?
                                        ↓ yes
                            Synthesize Evidence → Insight
```

“为什么昨天收入下降？”的最小动态路径是：确认指标与时间语义 → 检查新鲜度 → 总体对比 → country 拆解 → 自动选择下降贡献最大的 country → 在该过滤条件下分析 platform → 如指标支持再分析 channel。

## Dynamic Drill-down

`DimensionBreakdown` 保存当前/对比值，`ContributionResult` 使用 Python 确定性计算贡献，`DrillDownTarget` 选择下一层过滤目标。LLM 不计算百分比，也不能任意改变指标定义。

如果 country 平稳，Controller 可以在预算内 Replan 到数据新鲜度、其他受治理维度或上游血缘；不会无限循环。

## Evidence Chain

`ExpertInsight` 包含 summary、confidence（high/medium/low）、evidence、key_drivers、anomalies、suggestions 和 unresolved_questions。confidence 根据证据覆盖情况确定，不解释成模型概率；每个核心结论必须回指结构化 Evidence。

## Guards

- `max_steps=12`
- `max_tool_calls=10`
- `max_replans=2`
- `timeout=90s`

达到限制时返回已有证据、限制原因和未完成项，不生成无依据结论。企业聚合结果不发送给外部 LLM；LLM用于计划和文字组织，不用于指标计算。

## SQL Safety Boundary

```text
Expert → governed query tool → NL2SQLService → LangGraph
       → Context → Validate → Safety → Schema → EXPLAIN → Execute
```

禁止 `Expert → raw SQL → StarRocks`。危险 SQL、写操作和权限越界直接拒绝，不能进入 Heal。

## Failure Handling

- 指标未治理：停止查询并要求补充定义。
- 数据库离线：返回 `EXPERT_DATABASE_OFFLINE`，不使用 Fixture 冒充实时数据。
- 新鲜度未知：降低结论等级并保留 unresolved question。
- 维度未治理：停止该层下钻，例如当前收入指标没有已确认 channel。
- 达到预算：返回已完成步骤与现有证据。
- NL2SQL/EXPLAIN/Execution 失败：由 Trusted Workflow 分类处理。

## Known Limitations

- 当前只有有限指标与核心维度。
- Replay Evaluation 验证控制流程，不代表在线 DeepAgents 或数据库效果。
- 没有复杂长期 Memory、Sub-Agent 群或自动治理审批。
- 真实收入下降 Demo 仍需数据源恢复后完成在线验收。
