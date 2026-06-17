# ads.ads_user_active_retention_1d

## 业务说明

**定义**：统计用户的次日活跃留存情况，用于评估产品短期用户粘性。

**使用场景**：运营和产品团队使用，用于监控日常用户流失情况，评估新功能上线或运营活动对短期用户留存的影响。


### 指标含义

- `retention_rate` — 次日留存率，即当日活跃用户在次日再次活跃的比例
- `retention_count` — 次日留存用户数，即当日活跃且次日仍活跃的用户总数


### 来源表作用

- `ads.ads_user_active_retention_1d_mid` — 提供计算次日留存所需的中间汇总数据

---

文件：ads/ads_user_active_retention_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_user_active_retention_1d_mid`
    过滤条件：WHERE dt = '${date_var}'

**全部来源表**：ads.ads_user_active_retention_1d_mid