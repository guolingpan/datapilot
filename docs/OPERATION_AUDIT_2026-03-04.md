# 操作审计摘要（安全检查）

**审计时间**: 2026-03-04
**审计范围**: 本次血缘梳理执行过程（缺失表分析 + 实时调度文档生成）
**执行环境**: `conda run -n db_nl2sql python3`

---

## 一、结论

本次执行过程中：

- ✅ **未在 StarRocks 执行写入/删除类 SQL**
- ✅ **未执行 TRUNCATE / DROP / DELETE / UPDATE / INSERT**
- ✅ **未进行 DDL 变更（CREATE/ALTER/DROP）**
- ✅ **未调用危险 shell 清理命令（如 rm -rf）**

本次操作以**本地只读扫描与统计**为主，产物为 Markdown 文档。

---

## 二、为何出现 “truncate ... unsupported syntax” 提示

日志示例：

```text
'truncate table dwd.dwd_app_event_active_user_1d partition(...)' contains unsupported syntax.
Falling back to parsing as a 'Command'.
```

该提示来源于 **SQL 解析器（sqlglot）**，含义为：

1. 在扫描本地 SQL 文件时，解析器遇到某些方言语句；
2. 该语法未被当前方言规则完整识别；
3. 解析器降级为通用 `Command` 节点继续处理；
4. **这是“解析行为”，不是“数据库执行行为”。**

因此不会对 StarRocks 数据产生任何修改。

---

## 三、本次实际执行动作（按类别）

### 1) 本地文件读取

- 读取 `backend/data/table_layer_mapping.json`
- 读取实时/离线 SQL 目录进行血缘抽取（仅解析）

### 2) 本地统计计算

- 计算总表数、覆盖表数、缺失表数
- 计算分层覆盖率（ODS/DWD/DWM/DWS/ADS/DIM/OTHER）
- 进行缺失原因分类（src、hi_*、ods_* 等）

### 3) 本地文件写入（文档）

- `docs/DOLPHIN_REALTIME_SCHEDULE.md`
- `docs/LINEAGE_MISSING_TABLES.md`
- `docs/OPERATION_AUDIT_2026-03-04.md`（本文件）

---

## 四、风险评估

- 数据库风险：**低（未执行 DB 写操作）**
- 文件系统风险：**低（仅新增/更新 docs 文档）**
- 服务影响：**无线上服务变更**

---

## 五、后续建议

1. 对“仅解析”链路保留统一日志前缀（如 `[PARSE_ONLY]`），避免与执行日志混淆。
2. 若需进一步增强可审计性，可将每次执行命令与结果摘要落库（审计表）或输出到固定日志文件。
3. 对解析 warning 建立白名单，减少误报干扰。

---

**审计版本**: v1.0
**最后更新**: 2026-03-04
