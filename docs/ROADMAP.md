# DataPilot Roadmap

V1 进入功能冻结，只接受缺陷、安全和验收修复。

## P0 — Release Gates

- 完成业务 SQL、DDL、血缘、指标和快照的公开范围审批。
- 数据源恢复后执行 NL2SQL 的 EXPLAIN/Execution Evaluation。
- 使用真实数据执行 Expert Online Evaluation 与收入下降场景。

## P1 — Reliability

- 治理 Revenue Metric 的 channel 维度，或正式声明不支持。
- 固定可重复的非敏感测试数据窗口。
- 增加浏览器 E2E、Expert UI 视觉回归和前端 Chunk 优化。
- 对接企业行列权限、查询审计和预算控制。

## P2 — Post-V1

- 扩大 Metric/Glossary 覆盖并建立审批流程。
- 增加在线 Evaluation 趋势和发布门禁自动化。
- 评估向量检索主适配器收敛和数据资产增量同步。

GraphRAG、Agent Swarm、大规模 Sub-Agent、模型训练、新数据库与微服务拆分不属于 V1。
