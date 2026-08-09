# Demo: Trusted NL2SQL

## Scenario

**Question:** 查询最近 7 天美国 Android 新用户收入趋势。

## Product Flow

```text
Intent
→ Context Retrieval
→ Metric Recognition
→ Candidate Table Selection
→ SQL Generation
→ SQLGlot / Safety / Schema Validation
→ EXPLAIN
→ optional bounded Auto-Heal
→ Read-only Execution
→ Result
```

## UI Contract

界面只展示可公开步骤：已识别指标、候选表、过滤条件、验证状态、EXPLAIN 状态、修复次数、执行状态和结果。不得展示模型隐藏推理。

必须能看到业务映射，例如 `Android` 映射到受治理枚举值；映射依据来自 Context，而不是模型猜测。

## Safety Checks

- 只允许单条只读查询。
- SQLGlot AST 校验语法、表、字段和 WHERE。
- 自动注入结果行数限制。
- Safety rejection 不允许 Heal。
- 执行必须先通过 EXPLAIN。

## Current Offline Behavior

当前 `STARROCKS_OFFLINE_MODE=true`：系统可以完成 Context Retrieval、生成和离线校验，并明确显示“SQL 未执行”。EXPLAIN、Execution、真实结果和延迟均为 `not executed`。

数据库恢复后，验收必须检查：选表、指标、`country_code=US`、平台枚举、7 天日期范围、趋势 Group By、EXPLAIN 和返回数据。
