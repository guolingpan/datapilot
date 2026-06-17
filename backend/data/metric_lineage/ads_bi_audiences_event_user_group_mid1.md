# ads.ads_bi_audiences_event_user_group_mid1

## 业务说明

**定义**：统计App受众事件与订阅用户的分群中间数据，用于BI受众分析。

**使用场景**：BI和运营人员使用，分析特定受众群体的事件触发及订阅转化情况，辅助精细化运营与营销决策。


### 指标含义

- `user_cnt` — 特定受众分组下的去重触发用户数


### 过滤条件含义

- `a.event_time >= '2025-07-02 21:30:00'` → 限定25年7月2日21点半后的事件
- `st` → 限定用户的有效订阅状态


### 来源表作用

- `dwd.dwd_flow_app_audiences_event_view` — 提供App受众事件明细及用户标识
- `dwd.dwd_trade_subscription_user_view` — 提供用户的商业化订阅状态信息

---

文件：ads/ads_bi_audiences_event_user_group_mid1.sql
层级：ads

## CTE 血缘

### CTE: sc

  [MAIN] `dwd.dwd_flow_app_audiences_event_view`  别名 `a`
    用到字段：dt, user_id, monetization_id, audience_id, event_time, event_extra
    过滤条件：WHERE a.dt = '${date_var}' AND a.dt >= '2025-07-02' AND a.event_time >= '2025-07-02 21:30:00'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：sc, dwd.dwd_trade_subscription_user_view
    过滤条件：dt = '${date_var}' AND st

**全部来源表**：dwd.dwd_flow_app_audiences_event_view