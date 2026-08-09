# DataPilot V1 Release Checklist

> Review date: 2026-08-09
> Scope: V1 code and local offline release candidate

## Architecture

- [x] Standard Mode 保持 deterministic、fast、governed。
- [x] LangGraph 接管 Trusted NL2SQL 状态编排。
- [x] Expert Mode 具备 Planning、预算、动态下钻、Replan 和 Evidence Chain。
- [x] DeepAgents 无 raw SQL、DB、Shell、删除或 Sub-Agent 工具。
- [x] 两种模式共享 Data Context 和 Trusted NL2SQL。

## Tests

- [x] Backend 279 passed / 0 failed / 0 skipped。
- [x] Frontend typecheck passed。
- [x] Frontend production build passed。
- [x] LangGraph、Expert、Evaluation 定向测试通过。
- [x] 干净 Python 3.11 依赖安装和 `pip check` 通过。

## Evaluation

- [x] Offline Context 26/26。
- [x] Expert Fixture 6/6。
- [ ] NL2SQL EXPLAIN/Execution：not executed，数据库环境不可用。
- [ ] Online Expert Evaluation：not executed，数据库环境不可用。

## Demo

- [x] Data Context Demo 文档与离线能力一致。
- [x] Trusted NL2SQL Demo 明确 Offline/Online 边界。
- [x] Expert 分析 Fixture 流程通过。
- [ ] 真实收入下降端到端运行：not executed。

## Security

- [x] `_private/` 已忽略且没有文件被 Git 跟踪。
- [x] 工作区 `.env` 未被 Git 跟踪。
- [x] 已清理发现的固定内网 IP 与特定模型服务示例。
- [x] Agent SQL 安全旁路测试通过。
- [ ] 业务 SQL、DDL、指标、血缘和快照完成公开范围审批。
- [ ] 完整 Git 历史完成专业 Secret Scanning。

## Known Limitations

- StarRocks 当前离线，EXPLAIN、Execution 与在线分析未验收。
- Revenue Metric 的 channel 维度尚未治理。
- 治理指标仅 3 个，覆盖范围有限。
- Expert 6/6 是 Fixture 结果，不代表在线模型与数据库效果。
- 企业行列权限、配额和审批流仍需生产集成。

## Remaining P0

1. 公开发布前完成已跟踪和未跟踪业务数据资产的审批或隔离。
2. 数据源恢复后完成数据库级 NL2SQL 与 Expert 验收。

## Remaining P1

- 治理 channel 或明确不支持。
- 前端 E2E、视觉回归和 Chunk 优化。
- 固定非敏感可重复 Demo 数据窗口。

## Roadmap

见 [ROADMAP.md](ROADMAP.md)。

## Status

**DataPilot V1 — CODE FEATURE FROZEN / RELEASE GATES PENDING**

除 P0 Bug、安全修复和在线验收外，不再增加新功能。由于 Remaining P0 不为 0，不能标记为无条件发布完成。
