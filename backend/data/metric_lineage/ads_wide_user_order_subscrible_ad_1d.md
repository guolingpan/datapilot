# ads.ads_wide_user_order_subscrible_ad_1d

## 业务说明

**定义**：每日用户订单、订阅及广告行为宽表，用于分析用户商业化价值。

**使用场景**：商业化和运营团队使用。用于分析新老用户付费与广告变现行为，评估用户价值，优化买量投放与变现策略。


### 指标含义

- `is_order_user` — 当日是否有订单记录（订单数大于0）
- `is_subscription_user` — 当日是否有订阅记录（订阅数大于0）
- `is_ad_user` — 当日是否有广告行为（广告数大于0）
- `is_order_refund_user` — 当日是否发生订单退款
- `is_subscription_refund_user` — 当日是否发生订阅退款
- `is_new_order_user` — 当日是否有新用户订单
- `is_new_subscription_user` — 当日是否有新用户订阅
- `is_new_ad_user` — 当日是否有新用户广告行为
- `is_new_order_refund_user` — 当日是否发生新用户订单退款
- `is_new_subscription_refund_user` — 当日是否发生新用户订阅退款


### 过滤条件含义

- `is_valid_report_v3 = 1` → 筛选有效的V3版本广告上报数据
- `order_status IN (2, 5)` → 筛选已支付或已退款的有效订单
- `status IN (1, 2, 5)` → 筛选生效中、已支付或已退款的订阅


### 来源表作用

- `dim.dim_user_account_view` — 提供用户账户基础信息
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告匹配与归因明细数据
- `dwm.dwm_trade_user_order_1d` — 提供用户单日订单交易汇总数据
- `dim.dim_short_play_id_info` — 提供短剧基础属性信息
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户单日订阅交易汇总数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户单日广告变现收益数据
- `dim.dim_admob_amt_fix_rate_info` — 提供AdMob广告汇率转换信息

---

文件：ads/ads_wide_user_order_subscrible_ad_1d.sql
层级：ads

## CTE 血缘

### CTE: new_user

  [MAIN] `dim.dim_user_account_view`
    用到字段：user_id, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, dt, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1

### CTE: order_info

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `t1`
    用到字段：dt, user_id, platform, country_code, app_version, app_language, campaign_id, ad_match_id, pay_amt, pay_net_amt, pay_cnt, short_play_id, order_status
    过滤条件：WHERE t1.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `new_user`  别名 `t2`
    用到字段：pay_amt, pay_cnt, pay_net_amt, dt, order_status, user_id, match_id
    过滤条件：WHERE t1.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dim.dim_short_play_id_info`  别名 `t3`
    用到字段：short_play_code, pay_amt, pay_cnt, short_play_id, pay_net_amt, order_status
    过滤条件：WHERE t1.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `t1`
    用到字段：dt, user_id, platform, country_code, app_version, app_language, campaign_id, ad_match_id, short_play_code, pay_amt, pay_net_amt, pay_cnt, status
    过滤条件：WHERE t1.dt = '${date_var}' AND t1.status IN (1, 2, 5)

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `t1`
    用到字段：dt, user_id, platform, country_code, app_version, app_language, campaign_id, ad_match_id, short_play_code, ecpm, ad_unit_id
    过滤条件：WHERE t1.dt = '${date_var}'

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `t2`
    用到字段：ecpm, ad_unit, rate, dt, country_code
    过滤条件：WHERE t1.dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `order_info`

**输出指标（聚合）**：
  - `is_order_user` = `CASE WHEN SUM(order_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_order_user`
  - `is_subscription_user` = `CASE WHEN SUM(subscription_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_subscription_user`
  - `is_ad_user` = `CASE WHEN SUM(ad_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_ad_user`
  - `is_order_refund_user` = `CASE WHEN SUM(refund_order_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_order_refund_user`
  - `is_subscription_refund_user` = `CASE WHEN SUM(refund_subscription_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_subscription_refund_user`
  - `is_new_order_user` = `CASE WHEN SUM(new_user_order_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_new_order_user`
  - `is_new_subscription_user` = `CASE WHEN SUM(new_user_subscription_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_new_subscription_user`
  - `is_new_ad_user` = `CASE WHEN SUM(new_user_ad_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_new_ad_user`
  - `is_new_order_refund_user` = `CASE WHEN SUM(new_user_refund_order_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_new_order_refund_user`
  - `is_new_subscription_refund_user` = `CASE WHEN SUM(new_user_refund_subscription_cnt) OVER (PARTITION BY user_id) > 0 THEN 1 ELSE 0 END AS is_new_subscription_refund_user`

**全部来源表**：dim.dim_user_account_view | dwd.dwd_ad_bs_ad_match_view | dwm.dwm_trade_user_order_1d | new_user | dim.dim_short_play_id_info | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_ad_user_ad_revenue_1d | dim.dim_admob_amt_fix_rate_info | order_info