# ads.ads_user_pay_active_retention_research_1d

## 业务说明

**定义**：统计每日付费用户的活跃留存情况，面向用户生命周期与价值分析。

**使用场景**：运营和分析师使用。用于评估付费用户粘性与流失情况，指导制定促活和挽留策略，提升用户生命周期价值。


### 来源表作用

- `ads.ads_user_pay_active_retention_research_1d_mid` — 提供付费活跃留存的基础中间汇总数据

---

文件：ads/ads_user_pay_active_retention_research_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_user_pay_active_retention_research_1d_mid`
    过滤条件：WHERE dt = '${date_var}'

**全部来源表**：ads.ads_user_pay_active_retention_research_1d_mid