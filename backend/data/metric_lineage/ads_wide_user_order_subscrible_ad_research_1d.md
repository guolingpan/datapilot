# ads.ads_wide_user_order_subscrible_ad_research_1d

## 业务说明

**定义**：统计单日用户维度的订单、订阅、广告及退款行为标签，用于用户价值分析。

**使用场景**：运营和分析师使用，用于评估新老用户的变现能力（内购、订阅、广告）及退款情况，辅助制定商业化策略。


### 指标含义

- `is_order_user` — 是否为下单用户（当日订单数大于0则为1）
- `is_subscription_user` — 是否为订阅用户（当日订阅数大于0则为1）
- `is_ad_user` — 是否为广告变现用户（当日广告数大于0则为1）
- `is_order_refund_user` — 是否为订单退款用户（当日订单退款数大于0则为1）
- `is_subscription_refund_user` — 是否为订阅退款用户（当日订阅退款数大于0则为1）
- `is_new_order_user` — 是否为新下单用户（当日新用户订单数大于0则为1）
- `is_new_subscription_user` — 是否为新订阅用户（当日新用户订阅数大于0则为1）
- `is_new_ad_user` — 是否为新广告用户（当日新用户广告数大于0则为1）
- `is_new_order_refund_user` — 是否为新订单退款用户（当日新用户订单退款数大于0则为1）
- `is_new_subscription_refund_user` — 是否为新订阅退款用户（当日新用户订阅退款数大于0则为1）


### 过滤条件含义

- `is_valid_report_v3 = 1` → 筛选有效的V3版本广告上报数据
- `order_status IN (2, 5)` → 筛选状态为支付成功或退款的有效订单
- `status IN (1, 2, 5)` → 筛选状态为生效、成功或退款的有效订阅


### 来源表作用

- `dim.dim_user_account_view` — 提供基础用户账户信息
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告匹配明细，用于识别新用户广告行为
- `ads.ads_bs_day_report_v3` — 提供大盘广告收入修正系数
- `dwm.dwm_trade_user_order_research_view` — 提供用户维度的单日订单交易汇总数据
- `dim.dim_short_play_id_info` — 提供短剧基础信息维度关联
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户维度的单日订阅交易汇总数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户维度的单日广告收益汇总数据
- `dim.dim_admob_amt_fix_rate_info` — 提供Admob广告金额汇率或修正比例信息

---

文件：ads/ads_wide_user_order_subscrible_ad_research_1d.sql
层级：ads

## CTE 血缘

### CTE: new_user

  [MAIN] `dim.dim_user_account_view`
    用到字段：user_id, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, dt, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1

### CTE: ad_fix

  [MAIN] `ads.ads_bs_day_report_v3`
    用到字段：new_ad_income_fix, all_ad_income_fix, dt, new_unt, dau
    过滤条件：WHERE dt = '${date_var}'

### CTE: order_info

  [MAIN] `dwm.dwm_trade_user_order_research_view`  别名 `t1`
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
    用到字段：dt, user_id, platform, country_code, app_version, app_language, campaign_id, ad_match_id, short_play_code, ad_unit_id, ecpm
    过滤条件：WHERE t1.dt = '${date_var}'

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `t2`
    用到字段：ad_unit, ecpm, dt, rate, country_code
    过滤条件：WHERE t1.dt = '${date_var}'

  [MAIN] `ad_fix`  别名 `t4`
    用到字段：new_rate, ecpm, normal_rate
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

**全部来源表**：dim.dim_user_account_view | dwd.dwd_ad_bs_ad_match_view | ads.ads_bs_day_report_v3 | dwm.dwm_trade_user_order_research_view | new_user | dim.dim_short_play_id_info | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_ad_user_ad_revenue_1d | dim.dim_admob_amt_fix_rate_info | ad_fix | order_info