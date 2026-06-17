# ads.ads_user_event_active_retention_1d

## 业务说明

**定义**：统计用户次日活跃留存数据，面向用户粘性与活跃度监控场景。

**使用场景**：产品和运营人员使用，用于评估日常运营、产品改版对用户短期（次日）留存的实际效果。


### 指标含义

- `retention_rate` — 次日留存率，当日活跃用户在次日再次活跃的比例
- `retention_users` — 次日留存人数，当日活跃且次日仍活跃的用户数


### 来源表作用

- `ads.ads_user_event_active_retention_1d_mid` — 提供计算次日留存的中间汇总数据

---

文件：ads/ads_user_event_active_retention_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_user_event_active_retention_1d_mid`
    过滤条件：WHERE dt = '${date_var}'

**全部来源表**：ads.ads_user_event_active_retention_1d_mid