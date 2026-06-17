# ads.ads_bs_platform_day_report_v2_bak

## 业务说明

**定义**：平台每日业务汇总报表的备份数据，用于历史数据核对。

**使用场景**：数据和运营团队在数据异常或版本迭代时，用于对比和恢复平台日级别核心指标。


### 来源表作用

- `t5` — 提供平台每日汇总的基础指标数据

---

文件：ads/ads_bs_platform_day_report_v2_bak.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t5`

**全部来源表**：