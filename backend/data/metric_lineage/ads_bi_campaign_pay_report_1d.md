# ads.ads_bi_campaign_pay_report_1d

## 业务说明

**定义**：统计CPS渠道推广活动的每日订单、订阅及广告收益，用于评估投放回本情况。

**使用场景**：市场投放和分销运营人员使用，用于评估各CPS团队的推广ROI，优化投放策略和结算分佣。


### 指标含义

- `dollar` — 订单总金额，用户购买产生的流水
- `real_dollar_net` — 订单净收入，扣除渠道费等后的实际收入
- `real_dollar` — 订阅总金额，用户订阅产生的流水
- `ad_revenue` — 广告变现收入，用户看广告产生的收益


### 过滤条件含义

- `order_status = 2` → 仅统计支付成功的有效订单
- `TIMESTAMPDIFF(a.pay_time, b.create_time, SECOND) BETWEEN 0 AND 3600 * 24 * b.return_cycle` → 仅统计在约定回本周期内产生的支付
- `status IN (1, 2)` → 仅统计状态正常的有效订阅
- `a.event_name = 'ad_revenue'` → 筛选广告变现收益事件
- `LOWER(b.channel) = 'cps'` → 仅统计CPS分销渠道的数据


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告点击与用户的归因匹配关系
- `dim.dim_bs_promotion_view` — 提供推广活动的基础属性信息
- `dim.dim_mg_distribution_team_view` — 提供分销团队信息及回本周期配置
- `dwd.dwd_trade_bs_order_view` — 提供用户单次购买订单的金额数据
- `dwd.dwd_trade_subscription_user_view` — 提供用户连续订阅的金额数据
- `dwd.dwd_flow_app_event_all_view` — 提供用户产生的广告变现流水
- `ads.ads_wide_user_order_subscrible_ad_1d` — 提供用户维度的综合变现宽表数据

---

文件：ads/ads_bi_campaign_pay_report_1d.sql
层级：ads

## CTE 血缘

### CTE: campaign_match

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `a`
    用到字段：dt, id, user_id, utm_source, create_time, campaign_id
    过滤条件：WHERE dt <= '${date_var}'

  [MAIN] `dim.dim_bs_promotion_view`  别名 `b`
    用到字段：campaign_id, team_id, dt
    过滤条件：WHERE dt <= '${date_var}'

  [MAIN] `dim.dim_mg_distribution_team_view`  别名 `c`
    用到字段：return_cycle, id, team_id, dt
    过滤条件：WHERE dt <= '${date_var}'

### CTE: order_tb

  [MAIN] `campaign_match`  别名 `b`
    用到字段：team_id, id, create_time2, dt, user_id, dollar, real_dollar_net, country_code, campaign_id, platform, ad_match_id, pay_time, create_time, return_cycle, order_status
    过滤条件：WHERE a.dt = '${date_var}' AND TIMESTAMPDIFF(a.pay_time, b.create_time, SECOND) BETWEEN 0 AND 3600 * 24 * b.return_cycle

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：dt, user_id, dollar, real_dollar_net, country_code, campaign_id, platform, ad_match_id, pay_time, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status = 2

### CTE: subscription

  [MAIN] `campaign_match`  别名 `b`
    用到字段：team_id, id, create_time2, dt, user_id, real_dollar, real_dollar_net, country_code, campaign_id, platform, ad_match_id, pay_time, create_time, return_cycle, status
    过滤条件：WHERE a.dt = '${date_var}' AND TIMESTAMPDIFF(a.pay_time, b.create_time, SECOND) BETWEEN 0 AND 3600 * 24 * b.return_cycle

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, user_id, real_dollar, real_dollar_net, country_code, campaign_id, platform, ad_match_id, pay_time, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2)

### CTE: ad

  [MAIN] `campaign_match`  别名 `b`
    用到字段：team_id, campaign_id, dollar_fix, user_id, create_time, create_time2, return_cycle, dt, ecpm, rnk, app_version, event_extra
    过滤条件：WHERE TIMESTAMPDIFF(a.server_time, b.create_time, SECOND) BETWEEN 0 AND 3600 * 24 * b.return_cycle

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `air`
    用到字段：dollar_fix, ad_unit, rate, dt, ecpm, rnk, country_code, app_version, event_extra
    过滤条件：WHERE TIMESTAMPDIFF(a.server_time, b.create_time, SECOND) BETWEEN 0 AND 3600 * 24 * b.return_cycle

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：event_extra, dt, event_id, event_name, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'ad_revenue'

### CTE: pay

  [MAIN] `ads.ads_wide_user_order_subscrible_ad_1d`  别名 `a`
    用到字段：dt, country_code, campaign_id, platform, all_income_fix_amt, order_amt, subscription_amt, ad_amt_fix
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps'

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `b`
    用到字段：dt, all_income_fix_amt, order_amt, subscription_amt, ad_amt_fix, campaign_id, channel
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps'

  [MAIN] `dim.dim_bs_promotion_view`  别名 `c`
    用到字段：dt, all_income_fix_amt, order_amt, subscription_amt, ad_amt_fix, campaign_id, team_id
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps'

  [MAIN] `dim.dim_mg_distribution_team_view`  别名 `d`
    用到字段：dt, id, all_income_fix_amt, order_amt, subscription_amt, ad_amt_fix, team_id
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps'

### CTE: user

  [MAIN] `campaign_match`  别名 `a`
    用到字段：dt, team_id, campaign_id, user_id
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：platform, user_id, country_code
    过滤条件：WHERE a.dt = '${date_var}'

### CTE: url_click

  [MAIN] `dwd.dwd_flow_short_link_url_click_view`  别名 `a`
    用到字段：dt, platform, short_link_url
    过滤条件：WHERE a.dt = '${date_var}' AND LOWER(e.channel) = 'cps'

  [MAIN] `dim.dim_mg_short_link_url_view`  别名 `b`
    用到字段：campaign_id, short_link_url
    过滤条件：WHERE a.dt = '${date_var}' AND LOWER(e.channel) = 'cps'

  [MAIN] `dim.dim_bs_promotion_view`  别名 `c`
    用到字段：campaign_id, team_id
    过滤条件：WHERE a.dt = '${date_var}' AND LOWER(e.channel) = 'cps'

  [MAIN] `dim.dim_mg_distribution_team_view`  别名 `d`
    用到字段：id, team_id
    过滤条件：WHERE a.dt = '${date_var}' AND LOWER(e.channel) = 'cps'

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `e`
    用到字段：campaign_id, channel
    过滤条件：WHERE a.dt = '${date_var}' AND LOWER(e.channel) = 'cps'

### CTE: refund

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `a`
    用到字段：dt, country_code, campaign_id, platform, pay_net_amt, order_status
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps' AND order_status IN (4, 5)

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `b`
    用到字段：dt, campaign_id, order_status, channel
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps' AND order_status IN (4, 5)

  [MAIN] `dim.dim_bs_promotion_view`  别名 `c`
    用到字段：dt, campaign_id, team_id, order_status
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps' AND order_status IN (4, 5)

  [MAIN] `dim.dim_mg_distribution_team_view`  别名 `d`
    用到字段：dt, id, team_id, order_status
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps' AND order_status IN (4, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `a`
    用到字段：dt, country_code, campaign_id, platform, pay_net_amt, status
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps' AND status IN (4, 5)

### CTE: campaign_pay

  [MAIN] `order_tb`  别名 `t1`
    用到字段：country_code, campaign_id, platform, team_id, new_user_order, campaign_order, new_order_unt, campaign_order_net, dt

  [MAIN] `subscription`  别名 `t2`
    用到字段：country_code, campaign_id, platform, team_id, new_user_subscription, campaign_subscription, new_subscription_unt, campaign_subscription_net, dt

  [MAIN] `ad`  别名 `t3`
    用到字段：country_code, campaign_id, platform, team_id, new_ad_income_fix, campaign_ad_amt_fix, dt

  [MAIN] `pay`  别名 `t4`
    用到字段：country_code, campaign_id, platform, team_id, all_income_fix, all_order, all_subscription, all_ad_income_fix, dt

  [MAIN] `user`  别名 `t5`
    用到字段：country_code, campaign_id, platform, team_id, new_user_count, dt

  [MAIN] `url_click`  别名 `t6`
    用到字段：country_code, campaign_id, platform, team_id, clicks, dt

  [MAIN] `refund`  别名 `t7`
    用到字段：country_code, campaign_id, platform, team_id, all_refund_amt, dt

### CTE: campaign_pay2

  [MAIN] `campaign_pay`  别名 `a`
    用到字段：*, mode, rebate_type, new_user_count, rebate_value, clicks, team_id, platform, campaign_all_income_net, campaign_all_income_fix

  [MAIN] `dim.dim_mg_team_contract_view`  别名 `b`
    用到字段：mode, create_by, end_time, rebate_type, new_user_count, rebate_value, clicks, team_id, start_time, platform, campaign_all_income_net, campaign_all_income_fix, android_channel_fee, ios_channel_fee

## 最终 SELECT 血缘

  [MAIN] `campaign_pay2`

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dim.dim_bs_promotion_view | dim.dim_mg_distribution_team_view | campaign_match | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dim.dim_admob_amt_fix_rate_info | dwd.dwd_flow_app_event_all_view | ads.ads_wide_user_order_subscrible_ad_1d | dim.dim_mg_campaign_info_view | dim.dim_user_account_view | dwd.dwd_flow_short_link_url_click_view | dim.dim_mg_short_link_url_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | order_tb | subscription | ad | pay | user | url_click | refund | campaign_pay | dim.dim_mg_team_contract_view | campaign_pay2