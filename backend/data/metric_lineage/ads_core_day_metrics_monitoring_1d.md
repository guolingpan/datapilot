# ads.ads_core_day_metrics_monitoring_1d

## 业务说明

**定义**：每日核心业务监控报表，统计新增用户、收入及ARPU趋势。

**使用场景**：管理层和运营团队用于监控每日新增用户规模与变现能力，辅助评估获客质量及调整运营策略。


### 指标含义

- `new_all_income` — 新增总收入，计算当日新增用户产生的总收入金额
- `new_unt` — 新增去重用户数，使用Bitmap精确去重计算当日新增用户量
- `new_arpu` — 新增用户ARPU，计算公式为：新增总收入/新增去重用户数


### 过滤条件含义

- `platform IN (1, 2)` → 限定主流平台（如iOS与安卓双端）
- `NOT country_code IS NULL` → 排除国家/地区信息缺失的无效数据


### 来源表作用

- `ads.ads_core_day_metrics_monitoring_1d_mid` — 提供每日核心指标的轻度汇总基础数据

---

文件：ads/ads_core_day_metrics_monitoring_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_core_day_metrics_monitoring_1d_mid`
    过滤条件：WHERE dt = '${date_var}' AND platform IN (1, 2) AND NOT country_code IS NULL

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `new_all_income` = `SUM(new_all_income) AS new_all_income`
  - `new_unt` = `BITMAP_UNION_COUNT(new_unt) AS new_unt`
  - `new_arpu` = `COALESCE(SUM(new_all_income) / NULLIF(BITMAP_UNION_COUNT(new_unt), 0), 0) AS new_arpu`

**全部来源表**：ads.ads_core_day_metrics_monitoring_1d_mid