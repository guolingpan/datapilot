# dwd.dwd_ad_income_rate_1d

## 业务说明

**定义**：统计每日广告展示与Admob收益明细，用于分析广告变现效率。

**使用场景**：商业化团队和分析师使用，用于评估广告变现效率，从而优化广告展示策略并提升整体收益。


### 来源表作用

- `ods.ods_mg_admob_income` — 提供Admob平台每日原始广告收益数据
- `dwd.dwd_app_event_all_ad_impressions_1d` — 提供应用内每日广告展示次数明细数据

---

文件：dwd/dwd_ad_income_rate_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：ods.ods_mg_admob_income
    过滤条件：stat_date = TO_DATE('${date_var}')

  [LEFT] 内联子查询 `b`
    来源表：dwd.dwd_app_event_all_ad_impressions_1d
    过滤条件：dt = TO_DATE('${date_var}')

**全部来源表**：