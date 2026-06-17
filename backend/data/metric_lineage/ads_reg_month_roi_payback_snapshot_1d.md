# ads.ads_reg_month_roi_payback_snapshot_1d

## 业务说明

**定义**：统计按月注册用户的ROI及回本周期，用于评估营销获客的回收效果。

**使用场景**：市场投放与分析师使用。用于追踪各月新用户的变现收入与营销成本，优化投放预算分配。


### 指标含义

- `trade_revenue` — 用户的内购交易总收入（含订单与订阅）
- `ad_revenue` — 用户的广告变现总收入
- `roi` — 投资回报率（总变现收入除以总营销成本）
- `payback_days` — 用户生命周期内的平均回本天数


### 过滤条件含义

- `CAST(o.order_status AS VARCHAR) IN ('2', '5')` → 筛选已支付或已完成的有效订单
- `CAST(s.status AS VARCHAR) IN ('1', '2', '5')` → 筛选生效或已支付的有效订阅记录


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供新用户注册明细及设备匹配信息
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买订单的交易收入
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户连续订阅的交易收入
- `dwm.dwm_ad_user_ad_revenue` — 提供用户观看广告产生的变现收入

---

文件：ads/ads_reg_month_roi_payback_snapshot_1d.sql
层级：ads

## CTE 血缘

### CTE: const

### CTE: new_user_dedup

  [MAIN] `ads.ads_wide_user_create_v3_1d`  别名 `a`
    用到字段：dt, user_id, match_id
    过滤条件：WHERE TO_DATE(a.dt) BETWEEN c.obs_begin AND c.obs_end

  [MAIN] `const`  别名 `c`
    用到字段：obs_begin, obs_end
    过滤条件：WHERE TO_DATE(a.dt) BETWEEN c.obs_begin AND c.obs_end

### CTE: new_user

  [MAIN] `new_user_dedup`
    用到字段：user_id, reg_dt

### CTE: order_txn

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `o`
    用到字段：dt, user_id, pay_amt, order_status
    过滤条件：WHERE TO_DATE(o.dt) BETWEEN c.obs_begin AND c.obs_end AND CAST(o.order_status AS VARCHAR) IN ('2', '5')

  [MAIN] `const`  别名 `c`
    用到字段：obs_begin, obs_end
    过滤条件：WHERE TO_DATE(o.dt) BETWEEN c.obs_begin AND c.obs_end AND CAST(o.order_status AS VARCHAR) IN ('2', '5')

### CTE: sub_txn

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `s`
    用到字段：dt, user_id, pay_amt, status
    过滤条件：WHERE TO_DATE(s.dt) BETWEEN c.obs_begin AND c.obs_end AND CAST(s.status AS VARCHAR) IN ('1', '2', '5')

  [MAIN] `const`  别名 `c`
    用到字段：obs_begin, obs_end
    过滤条件：WHERE TO_DATE(s.dt) BETWEEN c.obs_begin AND c.obs_end AND CAST(s.status AS VARCHAR) IN ('1', '2', '5')

### CTE: txn_union

  [MAIN] `order_txn`
    用到字段：dt, user_id, amt

  [MAIN] `sub_txn`
    用到字段：dt, user_id, amt

### CTE: trade_revenue

  [MAIN] `txn_union`
    用到字段：dt, user_id, amt

### CTE: ad_revenue

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `a`
    用到字段：dt, user_id, ecpm
    过滤条件：WHERE TO_DATE(a.dt) BETWEEN c.obs_begin AND c.obs_end

  [MAIN] `const`  别名 `c`
    用到字段：obs_begin, obs_end
    过滤条件：WHERE TO_DATE(a.dt) BETWEEN c.obs_begin AND c.obs_end

### CTE: user_income

  [MAIN] `trade_revenue`
    用到字段：dt, user_id, pay_amt

  [MAIN] `ad_revenue`
    用到字段：dt, user_id, pay_amt

### CTE: user_window

  [MAIN] `new_user`  别名 `n`
    用到字段：reg_month, user_id, reg_dt, next_reg_dt

  [MAIN] `const`  别名 `c`
    用到字段：obs_end

  [MAIN] `user_income`  别名 `u`
    用到字段：pay_amt, dt, user_id

### CTE: cohort_agg

  [MAIN] `user_window`
    用到字段：reg_month, rev_1m, rev_2m, rev_3m, rev_4m, rev_5m, rev_6m, rev_7m, rev_8m, rev_9m, rev_10m, rev_11m, rev_12m

### CTE: spend_month

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`  别名 `bs`
    用到字段：cost_amt, cost_net_amt, dt
    过滤条件：WHERE CAST(bs.dt AS DATE) BETWEEN c.obs_begin AND c.obs_end

  [MAIN] `const`  别名 `c`
    用到字段：obs_begin, obs_end
    过滤条件：WHERE CAST(bs.dt AS DATE) BETWEEN c.obs_begin AND c.obs_end

## 最终 SELECT 血缘

  [MAIN] `cohort_agg`  别名 `a`
    用到字段：reg_month, new_user_cnt, income_1m, income_2m, income_3m, income_4m, income_5m, income_6m, income_7m, income_8m, income_9m, income_10m, income_11m, income_12m, dt, user_id, ecpm, match_id

  [CROSS] `const`  别名 `c`
    用到字段：obs_end, obs_begin

  [LEFT] `spend_month`  别名 `s`
    用到字段：month_spend, month_spend_net, reg_month, dt, user_id, pay_amt, status
    JOIN ON：a.reg_month = s.reg_month

**全部来源表**：ads.ads_wide_user_create_v3_1d | const | new_user_dedup | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | order_txn | sub_txn | txn_union | dwm.dwm_ad_user_ad_revenue_1d | trade_revenue | ad_revenue | new_user | user_income | user_window | dwm.dwm_ad_advert_place_cost_1d | cohort_agg | spend_month