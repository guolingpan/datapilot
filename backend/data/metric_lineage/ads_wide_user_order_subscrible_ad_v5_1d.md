# ads.ads_wide_user_order_subscrible_ad_v5_1d

## 业务说明

**定义**：统计每日用户的订单、订阅、广告及退款行为标签，用于商业化价值分析。

**使用场景**：商业化和运营团队用于分析用户变现能力，评估新老用户付费意愿及退款情况，从而优化变现与投放策略。


### 指标含义

- `is_order_user` — 是否下单用户，当日订单数大于0则为1
- `is_subscription_user` — 是否订阅用户，当日订阅数大于0则为1
- `is_ad_user` — 是否广告变现用户，当日看广告数大于0则为1
- `is_order_refund_user` — 是否订单退款用户，当日订单退款数大于0则为1
- `is_subscription_refund_user` — 是否订阅退款用户，当日订阅退款数大于0则为1
- `is_new_order_user` — 是否新下单用户，当日新用户订单数大于0则为1
- `is_new_subscription_user` — 是否新订阅用户，当日新用户订阅数大于0则为1
- `is_new_ad_user` — 是否新广告变现用户，当日新用户看广告数大于0则为1
- `is_new_order_refund_user` — 是否新订单退款用户，当日新用户订单退款数大于0为1
- `is_new_subscription_refund_user` — 是否新订阅退款用户，当日新用户订阅退款数大于0为1


### 过滤条件含义

- `is_valid_report_v5 = 1` → 仅保留v5版本的有效广告归因上报数据
- `order_status IN (2, 5)` → 仅统计支付成功或已退款的订单
- `status IN (1, 2, 5)` → 仅统计生效中或已退款的订阅记录


### 来源表作用

- `dim.dim_user_account_view` — 提供基础用户账户维度信息
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因匹配明细，用于识别新用户
- `dwm.dwm_trade_user_order_1d` — 提供用户单集购买及内购订单汇总数据
- `dim.dim_short_play_id_info` — 提供短剧基础属性维度信息
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户会员订阅汇总数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户观看广告产生的收益汇总数据
- `dim.dim_admob_amt_fix_rate_info` — 提供广告收入的汇率修正比例

---

文件：ads/ads_wide_user_order_subscrible_ad_v5_1d.sql
层级：ads

## CTE 血缘

### CTE: new_user

  [MAIN] `dim.dim_user_account_view`
    用到字段：user_id, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, dt, is_valid_report_v5
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v5 = 1

### CTE: order_info

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `t1`
    用到字段：dt, user_id, platform, country_code, app_version, app_language, campaign_id_v5, ad_match_id_v5, pay_amt, pay_net_amt, pay_cnt, short_play_id, order_status
    过滤条件：WHERE t1.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `new_user`  别名 `t2`
    用到字段：pay_amt, pay_cnt, pay_net_amt, dt, order_status, user_id, match_id
    过滤条件：WHERE t1.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dim.dim_short_play_id_info`  别名 `t3`
    用到字段：short_play_code, pay_amt, pay_cnt, short_play_id, pay_net_amt, order_status
    过滤条件：WHERE t1.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `t1`
    用到字段：dt, user_id, platform, country_code, app_version, app_language, campaign_id_v5, ad_match_id_v5, short_play_code, pay_amt, pay_net_amt, pay_cnt, status
    过滤条件：WHERE t1.dt = '${date_var}' AND t1.status IN (1, 2, 5)

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `t1`
    用到字段：dt, user_id, platform, country_code, app_version, app_language, campaign_id_v5, ad_match_id_v5, short_play_code, ecpm, ad_unit_id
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