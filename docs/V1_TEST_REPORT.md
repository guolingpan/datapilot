# DataPilot V1 Test Report

> Executed: 2026-08-09
> Backend runtime: clean Python 3.11 environment
> Database: offline

## Backend

```text
total:   279
passed:  279
failed:  0
skipped: 0
warning: 1 third-party warning
duration: 16.96s
```

唯一 warning 来自 Vanna 依赖内部仍使用 Pydantic V1 风格 class-based Config，不属于 DataPilot regression。

## Frontend

`npm run build` 连续执行：

- `vue-tsc -b`: passed
- `vite build`: passed
- modules transformed: 563
- non-blocking warning: Browserslist 数据需要后续更新

## Focused Suites

| Suite | Result |
|---|---:|
| LangGraph (`test_nl2sql_graph.py`) | 9 passed |
| Expert Agent/SSE | 11 passed |
| NL2SQL/Expert Evaluation | 10 passed |

这些测试包含 State、条件路由、Auto-Heal、Safety reject、最大重试、工具权限、步骤预算、动态下钻、Evidence Chain，以及 Expert 不能直接执行数据库 SQL。

## Evaluation Runs

- NL2SQL offline context: 26/26, average 45.59 ms.
- Expert fixture/replay: 6/6, average 0.20 ms, average 5.33 steps and 5.33 tool calls.
- StarRocks EXPLAIN/Execution: not executed; environment unavailable.
- Online Expert: not executed; environment unavailable.

## Failures

本轮没有测试失败。数据库级正确性仍未验证，不能由单元测试或 Fixture 替代。
