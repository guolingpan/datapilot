# ads.ads_inte_user_active_retention_1d

## 业务说明

**定义**：统计每日用户的次日活跃留存情况，用于评估用户粘性。

**使用场景**：产品和运营团队使用，用于监控日常用户留存趋势，评估产品改版或运营活动的短期吸引力。


### 来源表作用

- `ads.ads_inte_user_active_retention_1d_mid2` — 提供次日留存计算的底层汇总数据

---

文件：ads/ads_inte_user_active_retention_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_inte_user_active_retention_1d_mid2`
    过滤条件：WHERE dt = '${date_var}'

**全部来源表**：ads.ads_inte_user_active_retention_1d_mid2