# dwm.dwm_trade_user_order_click_1d

## 业务说明

**定义**：统计每日各用户的订单点击行为汇总，用于交易转化漏斗分析。

**使用场景**：产品和运营人员使用，用于评估订单页面的用户活跃度与点击转化情况，辅助优化下单流程。


### 指标含义

- `order_click_cnt` — 用户当日触发订单点击事件的总次数。


### 过滤条件含义

- `event_name IN ('order_click') AND NOT user_id IS NULL` → 筛选出已登录用户的订单点击事件。


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端全量事件中的点击行为明细。

---

文件：dwm/dwm_trade_user_order_click_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('order_click') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view