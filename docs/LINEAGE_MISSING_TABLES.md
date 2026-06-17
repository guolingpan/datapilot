# 血缘缺失表分析报告

**分析时间**: 2026-03-04
**总表数（StarRocks）**: 251
**已覆盖表数（SQL 血缘）**: 131
**缺失表数**: 120
**覆盖率**: 52.19%

---

## 一、扫描统计

| 类型 | 扫描文件 | 成功 | 失败 | 血缘事件 |
|------|---------:|-----:|-----:|---------:|
| REALTIME | 266 | 266 | 0 | 267 |
| BATCH | 120 | 120 | 0 | 119 |

> 说明：扫描过程中存在少量 SQL 方言兼容警告（如 `truncate ... partition(...)`），但未导致失败，`failed_files = 0`。

---

## 二、按分层覆盖情况

| 分层 | 总表数 | 已覆盖 | 缺失 | 覆盖率 |
|------|------:|------:|----:|------:|
| ADS | 102 | 71 | 31 | 69.61% |
| DWD | 25 | 23 | 2 | 92.00% |
| DWM | 9 | 6 | 3 | 66.67% |
| DWS | 3 | 3 | 0 | 100.00% |
| DIM | 6 | 5 | 1 | 83.33% |
| ODS | 84 | 21 | 63 | 25.00% |
| OTHER | 22 | 2 | 20 | 9.09% |

---

## 三、缺失原因分类

### A. Flink 实时源表（常见非 SQL 产物，1）

- `src.src_app_event_all_log`

### B. 历史 ODS 表（hi_*，6）

- `ods.hi_admob_income_day`
- `ods.hi_admob_income_day1`
- `ods.hi_bonus_record`
- `ods.hi_class_new`
- `ods.hi_short_play`
- `ods.hi_user`

### C. ODS 同步类表（可能 CDC/外部同步，53）

示例（前 20 张）：

- `ods.ods_bs_app_report`
- `ods.ods_bs_country_timezone`
- `ods.ods_bs_drama_unlock`
- `ods.ods_bs_sign_bonus`
- `ods.ods_bs_third_pay_marketing`
- `ods.ods_bs_third_pay_order`
- `ods.ods_bs_watch_history`
- `ods.ods_mg_ad_daily_account`
- `ods.ods_mg_ad_daily_report_hourly`
- `ods.ods_mg_ad_group`
- `ods.ods_mg_admob_income_day`
- `ods.ods_mg_auto_ad`
- `ods.ods_mg_auto_ad_adcreative`
- `ods.ods_mg_auto_ad_adset`
- `ods.ods_mg_auto_ad_campaign`
- `ods.ods_mg_auto_adgroup`
- `ods.ods_mg_auto_campaign`
- `ods.ods_mg_banner_short_play`
- `ods.ods_mg_channel_fee_config`
- `ods.ods_mg_class_language`

### D. 其他缺失表（60）

主要分布于 `ads.*` 与 `other` 分层，通常由以下情况导致：

1. 目标表存在但 SQL 文件不在当前扫描目录；
2. 表由外部链路（API/同步任务）产出，不经过 SQL；
3. 历史表/废弃表未清理。

---

## 四、结论与建议

1. **缺失主要集中在 ODS 层**（63 张），符合“CDC/外部同步链路难以通过 SQL 自动抽取”的特征。
2. **优先补录手动血缘补丁**：`src.*` 与核心 `ods.ods_*` 表。
3. **建立非 SQL 血缘字典**：将 Flink 任务、Dolphin 调度节点、目标表三者映射固化。
4. **持续治理**：每周自动输出“新增缺失表”差异报告，避免漏管。

---

**文档版本**: v1.0
**最后更新**: 2026-03-04
