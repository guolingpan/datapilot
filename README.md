# DataPilot — AI Data Copilot for Enterprise Analytics

面向企业数据分析场景的 AI Data Copilot。DataPilot 通过 Governed Data Context 理解数据资产、指标语义和血缘，通过 Trusted NL2SQL 安全访问数据，并用 Expert Mode 组织复杂、多步骤的数据调查。

## Overview

产品主线是：懂数据 → 找数据 → 查数据 → 分析数据 → 给出有证据的洞察。系统同时提供快速、确定性的 Standard Mode，以及受预算和工具边界约束的 Expert Mode。

## Problem

普通 NL2SQL 只把 Schema 交给模型，容易选错表、误解指标、遗漏过滤条件或生成危险 SQL。企业分析还要求口径、数据新鲜度、权限、血缘和结果证据都可解释。

## Core Capabilities

1. **Governed Data Context**：统一检索 Metadata、Metrics、Glossary、Business Rules、Lineage 和 SQL Examples。
2. **Trusted NL2SQL**：以 LangGraph 编排生成、校验、安全检查、EXPLAIN、有限修复和只读执行。
3. **Governed Analysis**：Expert Mode 使用受治理工具进行 Planning、动态下钻、确定性贡献计算和 Evidence Chain。

## Architecture

```text
User
  ↓
Mode Router
  ├─ Standard Mode → Skill Router → Trusted NL2SQL ─┐
  └─ Expert Mode → DeepAgents Planner              │
                    ↓                              │
               Expert Controller                  │
                    ↓                              │
               Governed Tools ─────────────────────┘
                    ↓
Data Context Layer
  ├─ Metadata   ├─ Metrics      ├─ Glossary
  ├─ Rules      ├─ Lineage      └─ SQL Examples
                    ↓
LangGraph Trusted Workflow
  Resolve → Generate → Validate/Safety/Schema → EXPLAIN
                       ↖ Heal (bounded)          ↓
                                         Read-only Execute
                    ↓
                 StarRocks
                    ↓
              Analysis → Insight
```

详细职责见 [系统架构](docs/architecture/DATAPILOT_ARCHITECTURE.md)。

## Standard Mode

默认模式，适合数据资产问答、血缘、简单 NL2SQL 和单次指标查询。它复用固定 Skill 路由与 Trusted Workflow，追求低成本、低延迟和确定性。

## Expert Mode

面向复杂数据调查。DeepAgents 只负责高层计划；Expert Controller 控制步骤、工具调用、超时、Replan 和证据；所有查询仍必须进入 Trusted NL2SQL。当前不是通用自主决策系统。

## Data Context

`backend/context/` 提供统一的企业语义入口。检索结果带来源和可信度，deprecated 证据默认不进入生成上下文。详见 [Data Context](docs/architecture/DATA_CONTEXT.md)。

## Trusted NL2SQL

`backend/nl2sql/` 将 ContextResolver、Generator、Validator、Safety、Schema、EXPLAIN、Auto-Heal、Executor 和 Summarizer 解耦；LangGraph 只负责编排状态。详见 [Trusted NL2SQL](docs/architecture/TRUSTED_NL2SQL.md)。

## LangGraph Workflow

Graph State 保存问题、上下文、SQL、验证结果、重试计数、错误、trace 和 latency。Conditional Edge 区分可修复错误、安全拒绝、执行失败与成功，重试受 `max_retries` 限制。

## DeepAgents

DeepAgents 用于复杂任务的 Planning/Todo，不持有数据库、Shell、文件删除或任意 SQL 工具。Expert Controller 才是执行治理边界。

## Data Lineage

血缘服务支持上下游、字段血缘和影响分析；离线时使用持久化血缘与本地数据资产，不把实时状态伪装成已验证结果。

## Governed Analysis

分析 SQL 优先来自受治理 Metric Context。时间列、时区、默认对比与新鲜度由指标语义提供；贡献计算和目标选择采用确定性逻辑，LLM 不负责数值计算。

## Evaluation

- NL2SQL 离线 Context：26/26；历史在线生成：23/26，修复后的 3 个失败用例定向回归 3/3。
- Expert Fixture：6/6，平均 5.33 steps / 5.33 tool calls；该结果只验证控制器、工具路由、预算和证据链，不代表真实数据库效果。
- 当前 StarRocks 不可用，EXPLAIN、Execution 和在线 Expert 指标均为 `not executed`。

详见 [NL2SQL 报告](docs/evaluation/NL2SQL_V1_REPORT.md) 与 [Expert 报告](docs/evaluation/EXPERT_V1_REPORT.md)。

## Safety

所有 SQL 必须只读，经过 SQLGlot AST、安全、Schema 和行数限制；危险请求直接拒绝，不能通过 Heal 改写后执行。生产环境仍应使用只读数据库账号、网络隔离和查询配额。详见 [安全审查](docs/SECURITY_REVIEW.md)。

## Demo

- [理解指标与数据资产](docs/demo/warehouse_context.md)
- [可信自然语言查询](docs/demo/trusted_nl2sql.md)
- [收入下降调查](docs/demo/expert_revenue_analysis.md)

离线模式只展示上下文、SQL 和校验结果；查询结果必须标注 Fixture，不能表示实时数据。

## Tech Stack

FastAPI、Vue 3、LangGraph、DeepAgents、SQLGlot、StarRocks、SQLite/MySQL、Redis、Neo4j，以及可插拔的向量检索适配器。

## Quick Start

推荐 Python 3.11 和 Node.js 20+。

```bash
cd /path/to/datapilot
python3.11 -m venv .venv311
source .venv311/bin/activate
pip install -r backend/requirements.txt
```

在 `backend/.env` 中配置运行参数。无数据库时显式设置：

```env
STARROCKS_OFFLINE_MODE=true
```

启动后端：

```bash
uvicorn backend.main:app --reload --port 8000
```

启动前端：

```bash
cd frontend
npm ci
npm run dev
```

访问 `http://localhost:5173`。离线状态可通过 `GET /health/db` 确认。

## Project Structure

```text
backend/
  agent/       mode router and skills
  context/     governed data context
  nl2sql/      trusted query pipeline and graph
  expert/      planning, tools, controller and evidence
  analysis/    governed metric analysis
  evaluation/  evaluation datasets and runners
frontend/       Vue application
docs/           project documentation
```

## Documentation

- [Architecture](docs/architecture/DATAPILOT_ARCHITECTURE.md)
- [Data Context](docs/architecture/DATA_CONTEXT.md)
- [Trusted NL2SQL](docs/architecture/TRUSTED_NL2SQL.md)
- [Expert Mode](docs/architecture/EXPERT_MODE.md)
- [V1 Test Report](docs/V1_TEST_REPORT.md)
- [V1 Release Checklist](docs/V1_RELEASE_CHECKLIST.md)

## Roadmap

V1 已冻结新增能力。后续仅在真实数据源恢复后补充在线 Evaluation、字段治理与运行可靠性验证，见 [Roadmap](docs/ROADMAP.md)。
