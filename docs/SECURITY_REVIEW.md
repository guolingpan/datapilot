# DataPilot V1 Security Review

> Review date: 2026-08-09
> Scope: environment files, YAML/JSON/Python/TypeScript/Vue/Shell, CI, docs, DDL, SQL and snapshots.

## Summary

代码侧 SQL 安全边界已建立，但仓库包含业务数据资产和历史 SQL 快照，公开范围尚未获得确认。此审查不声明任何公司资料可以公开。

## SAFE

- `backend/.env` 被 `.gitignore` 忽略，且当前未被 Git 跟踪。
- `_private/` 已被忽略，当前没有个人资料被 Git 跟踪。
- `.env.example` 与 `backend/.env.example` 使用占位值，不应包含真实密钥。
- Expert Mode 不暴露 raw SQL、DB、Shell、删除或子代理工具。
- 查询进入 SQLGlot、只读 Safety、Schema、EXPLAIN、LIMIT 和受控 Executor。
- 测试与文档没有输出本地 `.env` 的真实值。

## SANITIZED

- `.gitlab-ci.yml` 的固定内网环境 URL 已替换为受保护变量 `PUBLIC_APP_URL`。
- `docs/FLINK_LINEAGE.md` 的测试数据库 IP 和用户名已替换为占位描述。
- 根 `.env.example` 的特定模型服务地址与模型名已替换为通用占位值。
- 个人 PDF、个人问答及带个人话术的旧文档已从 `docs/` 本地迁移到 `_private/interview/archive/`；这些源文件当时未被 Git 跟踪。

## MANUAL REVIEW REQUIRED

以下内容具有潜在企业敏感性，不能自动判定可公开：

| Asset | Current Git state | Risk |
|---|---|---|
| `docs/us_views_sql/` | 95 个文件已跟踪 | 真实视图 SQL、表字段、业务规则和依赖关系 |
| `backend/data/warehouse_snapshot/` | 7 个文件已跟踪 | 元数据、指标、文档和血缘快照 |
| `docs/ddl建表.txt`、`docs/us_views.md`、`docs/us_views_realtime.sql`、`docs/us_view_columns.txt` | 已跟踪 | DDL、列定义、表关系和业务实现 |
| `docs/dataware/` | 当前未跟踪，约 17 MB | 离线/实时/Flink 任务、文档、脚本及办公附件 |
| `docs/METRICS.md`、指标与血缘文档 | 混合状态 | 公司指标口径、上下游和负责人信息 |
| `.gitlab-ci.yml` runner/tag/deploy layout | 已跟踪 | 基础设施命名与发布流程，仍需平台负责人审核 |

## Credential Findings

文本扫描命中的大部分 `password/token/key` 是配置字段名、占位值、代码变量或测试值。未发现被 Git 跟踪的 `.env`、PEM、私钥或证书文件。该结果不是专业 secret scanner 的替代品；发布前仍应使用仓库级 Secret Scanning 并轮换任何曾在聊天、日志或历史提交中出现的凭据。

## Required Before Public Release

1. 数据负责人逐项审批上述业务 SQL、DDL、血缘、指标和快照。
2. 未获批准的资产从 Git tracking 移除但保留本地，并评估历史提交风险；未经明确授权不得重写历史。
3. 使用 Secret Scanner 检查完整 Git 历史，而不只检查工作区。
4. 确认 CI runner tag、部署路径、镜像仓库和域名是否允许公开。
5. 生产环境使用只读 StarRocks 账号、最小权限、查询配额、网络白名单和审计日志。

## Conclusion

应用代码可以继续进行本地 V1 冻结验收；仓库当前不应直接作为公开仓库发布。业务数据资产公开范围属于 `MANUAL REVIEW REQUIRED`，是公开发布前的 P0 门禁。
