# Trusted NL2SQL

## Workflow

```text
Question
  ↓
Resolve Context
  ↓
Generate SQL
  ↓
Validate → Safety Check → Schema Check
  ↓
EXPLAIN
  ├── pass → Execute
  └── retryable failure → Heal → Validate → EXPLAIN
  ↓
Result Summary
```

LangGraph 位于 `backend/nl2sql/graph/`，只编排现有服务，不复制 Context、生成、验证、安全、修复和执行逻辑。

## LangGraph Model

- **State**：question、session、context、generated/validated SQL、validation、EXPLAIN、execution、error、retry_count、max_retries、messages、trace、latency。
- **Node**：每个节点调用一个既有能力，并把结构化结果写回 State。
- **Edge**：定义正常执行顺序。
- **Conditional Edge**：依据错误分类进入 execute、heal、reject 或 graceful failure。
- **Retry**：只对可修复错误执行，且不得超过 `max_retries`。

## Error Policy

| Classification | Examples | Route |
|---|---|---|
| RETRYABLE_ERROR | syntax、unknown table/column、EXPLAIN failure | Heal 后重新校验 |
| NON_RETRYABLE_ERROR | 缺少治理上下文、不可恢复的执行错误 | 停止并说明原因 |
| SAFETY_REJECTED | write SQL、危险语句、权限越界 | 直接拒绝，禁止 Heal |
| EXECUTION_FAILED | 校验和 EXPLAIN 后执行失败 | 返回失败，不伪造结果 |
| SUCCESS | 校验、EXPLAIN 和执行完成 | 汇总结果 |

## SQLGlot and Dialect

系统执行引擎是 StarRocks。统一策略位于 `backend/core/sql_dialect.py`：优先使用 SQLGlot 的 `starrocks` parser；对历史 MySQL-compatible 语法允许受控 fallback 到 `mysql`。Execution Dialect 始终是 StarRocks，各模块不得私自硬编码方言。

SQLGlot AST 用于只读判断、表与字段提取、过滤条件评估和 LIMIT 治理，不使用字符串 contains 代替语法分析。

## Validation and Safety

Validator 验证 SQL 语法与结构；Safety 拒绝写入、DDL、多语句和危险操作；Schema Check 根据 Data Context 检查表字段；Executor 注入行数上限并使用受控数据库适配器。

## EXPLAIN and Auto-Heal

在线执行必须先通过 EXPLAIN。可修复错误将错误摘要和原 SQL交给 Healer，再走完整 Validate/Safety/Schema/EXPLAIN 链路。安全拒绝不能通过改写绕过，达到重试上限后优雅失败。

## Agent Boundary

Standard Skill 和 Expert Tool 都只能调用 `NL2SQLService`。DeepAgents 没有数据库、raw SQL、Shell 或文件工具；即使查询由受治理 Metric SQL 构造，也必须进入同一 Graph。因此 Agent 决定“查什么”，Trusted NL2SQL 决定“如何安全地查”。

## Offline Behavior

`STARROCKS_OFFLINE_MODE=true` 时不创建执行数据库适配器，不调用 EXPLAIN 或 Execute。系统可展示生成 SQL及离线校验状态，但必须明确“未执行查询”。
