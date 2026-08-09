# DataPilot V1 Architecture

## Scope

DataPilot V1 是一个面向企业分析的数据副驾，不是通用自治系统。它把企业数据语义、只读查询治理和多步调查分成独立边界。

## Runtime

```text
User
  ↓
Mode Router
  ├── Standard Mode
  │     ↓
  │   Skill Router
  │     ↓
  │   Trusted NL2SQL
  │     ↓
  │   LangGraph
  │
  └── Expert Mode
        ↓
      DeepAgents Planner
        ↓
      Expert Controller
        ↓
      Governed Tools
        ↓
      Trusted NL2SQL
        ↓
      LangGraph
        ↓
      StarRocks
```

两种模式共享 Data Context 和 Trusted NL2SQL，不存在 Expert 直接访问数据库的旁路。

## Data Context Layer

```text
Data Context
├── Metadata
├── Metrics
├── Glossary
├── Business Rules
├── Lineage
└── SQL Examples
```

`DataContextService` 是 NL2SQL、资产问答与 Expert Tools 的统一语义入口。Repository 读取治理资产，Builder 合并、排序并返回带来源的上下文。

## Component Responsibilities

| Component | Responsibility | Explicit non-responsibility |
|---|---|---|
| Mode Router | 尊重用户选择的 standard/expert 模式并分派 Skill | 不推断或执行 SQL |
| Skill Router | Standard Mode 的单用途能力选择 | 不承担复杂计划 |
| DeepAgents | Expert 高层 Planning/Todo/Replan | 不执行 SQL、不计算贡献、不接触数据库 |
| Expert Controller | 步骤与工具预算、超时、证据、确定性下钻 | 不允许自由工具扩展 |
| Governed Tools | 暴露有 Schema、权限和 trace 的能力 | 不暴露 raw SQL/DB/Shell |
| LangGraph | NL2SQL State、Node、Edge、条件路由与有限重试 | 不重复实现指标和 SQL 业务逻辑 |
| Data Context | 企业元数据、指标和业务语义 | 不生成查询结果 |
| StarRocks Adapter | 只读 EXPLAIN 和受限执行 | 不接受未经治理的 SQL |

## Standard Mode

默认请求进入 Orchestrator 和单个 Skill。简单查询调用 `NL2SQLService`，由 LangGraph 完成可信链路；资产和血缘问题直接调用对应服务。该模式追求快速、确定性和较低模型成本。

## Expert Mode

只有显式 `mode=expert` 且意图为复杂分析时进入 `ExpertAnalysisSkill`。Planner 产生高层计划，Controller 通过工具执行整体对比、维度拆解、动态目标选择、有限 Replan 和证据汇总。

## State and Evidence

NL2SQL State 保留问题、上下文、生成/验证 SQL、验证与 EXPLAIN 结果、执行结果、错误、重试、trace 和 latency。Expert 的 Evidence 记录来源、维度、过滤条件、数值与工具 trace；最终 Driver 必须能回指证据。

## Deployment Modes

- Online：连接 StarRocks，允许治理后的 EXPLAIN 和只读执行。
- Offline：只加载本地资产并生成/校验 SQL；不执行查询。Expert 分析返回明确的数据库离线状态。

## Known Limitations

- 当前受治理指标数量有限，不能外推到任意企业指标。
- 收入指标尚无已确认的 channel 维度，系统不会猜测。
- 当前环境未连接 StarRocks，在线 Evaluation 与真实分析尚未执行。
- 数据权限目前以服务边界和只读策略为主，生产级行列权限仍需对接企业权限体系。
