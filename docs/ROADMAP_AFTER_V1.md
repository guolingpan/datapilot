# Roadmap After V1

> 本文件只记录冻结后的候选事项，不代表承诺，不进入当前 V1。

## 数据治理

- 为收入指标确认真实 channel 字段、来源表和口径后再发布维度。
- 增加最新分区、延迟、行数波动等运行态 freshness 探针。
- 扩充指标版本、负责人、审批记录和废弃流程。

## Evaluation

- StarRocks 恢复后运行 online NL2SQL EXPLAIN / Execution Benchmark。
- 运行 DeepAgents + StarRocks 的 online Expert Evaluation。
- 记录线上 latency、tool calls、token 和成本。
- 增加固定数据环境的三次连续 Demo 回归。

## 分析能力

- 在指标治理支持后增加 user_type、app_version 等候选维度。
- 评估异常检测和数据质量证据进入 Replan 的收益。
- 增加复杂自然语言日期，但继续以 Metric 时间语义为准。

## 工程治理

- 在全新 Python 3.11 环境重建依赖锁并执行 `pip check`。
- 增加前端组件测试和浏览器 E2E。
- 优化 Shiki 和 MainView 大 Chunk。
- 明确 Chroma 与 Qdrant 的主方案和可选 Adapter。

## 明确不自动进入路线图

- Agent Swarm 或大量 Sub-Agent。
- GraphRAG。
- 新向量数据库。
- Java 重写或微服务拆分。
- 自定义模型训练、LoRA。
- Doris 迁移，除非数据平台迁移计划重新确认。
