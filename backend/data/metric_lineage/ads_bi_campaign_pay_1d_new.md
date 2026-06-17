# ads.ads_bi_campaign_pay_1d_new

## 业务说明

**定义**：每日广告投放计划（Campaign）维度的拉新、转化及收益ROI报表。

**使用场景**：市场投放与商业化团队使用，用于评估各广告计划的拉新成本、付费转化率及回本情况，优化投放策略。


### 指标含义

- `new_user_count` — 广告计划带来的新增用户总数
- `new_user_pay_count` — 新增用户中产生订单或订阅的去重付费人数
- `new_user_income_fix` — 新增用户带来的总收入（订单+订阅）
- `new_user_order` — 新增用户带来的单次订单总收入
- `new_user_subscription` — 新增用户带来的订阅总收入
- `new_ad_income_fix` — 新增用户带来的广告变现总收入
- `new_user_refund_subscription` — 新增用户的订阅退款总金额
- `all_income_fix` — 该计划带来的整体总收入
- `all_order` — 该计划带来的整体订单总收入
- `all_subscription` — 该计划带来的整体订阅总收入


### 过滤条件含义

- `order_status = 2` → 仅统计支付成功的订单
- `status IN (1, 2)` → 仅统计状态为有效的订阅记录
- `a.event_name = 'ad_revenue'` → 仅筛选广告变现收益事件
- `LOWER(b.channel) = 'cps'` → 仅统计CPS渠道的整体收益
- `TIMESTAMPDIFF(a.pay_time, b.create_time, SECOND) BETWEEN 0 AND 3600 * 24 * b.return_cycle` → 限制支付时间在团队设定的归因回本周期内


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告点击与用户的归因匹配明细
- `dim.dim_bs_promotion_view` — 提供广告计划与推广团队的维度信息
- `dim.dim_mg_distribution_team_view` — 提供推广团队的回本周期配置信息
- `dwd.dwd_trade_bs_order_view` — 提供单次购买订单的交易明细
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅购买的交易明细
- `dwd.dwd_flow_app_event_all_view` — 提供App内广告变现事件流水
- `ads.ads_wide_user_order_subscrible_ad_1d` — 提供用户维度的整体收益汇总数据
- `dim.dim_user_account_view` — 提供用户基础账户信息

---

文件：ads/ads_bi_campaign_pay_1d_new.sql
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
    用到字段：return_cycle, team_id, dt
    过滤条件：WHERE dt <= '${date_var}'

### CTE: order_tb

  [MAIN] `campaign_match`  别名 `b`
    用到字段：id, create_time2, dt, user_id, dollar, country_code, campaign_id, platform, ad_match_id, pay_time, create_time, return_cycle, order_status
    过滤条件：WHERE a.dt = '${date_var}' AND TIMESTAMPDIFF(a.pay_time, b.create_time, SECOND) BETWEEN 0 AND 3600 * 24 * b.return_cycle

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：dt, user_id, dollar, country_code, campaign_id, platform, ad_match_id, pay_time, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status = 2

### CTE: subscription

  [MAIN] `campaign_match`  别名 `b`
    用到字段：id, create_time2, dt, user_id, real_dollar, country_code, campaign_id, platform, ad_match_id, pay_time, create_time, return_cycle, status
    过滤条件：WHERE a.dt = '${date_var}' AND TIMESTAMPDIFF(a.pay_time, b.create_time, SECOND) BETWEEN 0 AND 3600 * 24 * b.return_cycle

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, user_id, real_dollar, country_code, campaign_id, platform, ad_match_id, pay_time, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2)

### CTE: ad

  [MAIN] `campaign_match`  别名 `b`
    用到字段：campaign_id, dollar_fix, user_id, create_time, create_time2, return_cycle, dt, ecpm, rnk, app_version, event_extra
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

### CTE: user

  [MAIN] `campaign_match`  别名 `a`
    用到字段：dt, campaign_id, user_id
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：platform, user_id, country_code
    过滤条件：WHERE a.dt = '${date_var}'

### CTE: refund

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `a`
    用到字段：dt, country_code, campaign_id, platform, pay_net_amt, order_status
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps' AND order_status IN (4, 5)

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `b`
    用到字段：dt, campaign_id, order_status, channel
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps' AND order_status IN (4, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `a`
    用到字段：dt, country_code, campaign_id, platform, pay_net_amt, status
    过滤条件：WHERE dt = '${date_var}' AND LOWER(b.channel) = 'cps' AND status IN (4, 5)

## 最终 SELECT 血缘

  [MAIN] `order_tb`  别名 `t1`
    用到字段：country_code, campaign_id, platform, new_user_order, campaign_order, new_order_unt, dt

  [LEFT] `subscription`  别名 `t2`
    用到字段：country_code, campaign_id, platform, new_user_subscription, campaign_subscription, new_subscription_unt, dt
    JOIN ON：t1.dt = t2.dt AND t1.country_code = t2.country_code AND t1.campaign_id = t2.campaign_id AND t1.platform = t2.platform

  [LEFT] `ad`  别名 `t3`
    用到字段：country_code, campaign_id, platform, new_ad_income_fix, campaign_ad_amt_fix, dt
    JOIN ON：t1.dt = t3.dt AND t1.country_code = t3.country_code AND t1.campaign_id = t3.campaign_id AND t1.platform = t3.platform

  [LEFT] `pay`  别名 `t4`
    用到字段：country_code, campaign_id, platform, all_income_fix, all_order, all_subscription, all_ad_income_fix, dt
    JOIN ON：t1.dt = t4.dt AND t1.country_code = t4.country_code AND t1.campaign_id = t4.campaign_id AND t1.platform = t4.platform

  [LEFT] `user`  别名 `t5`
    用到字段：country_code, campaign_id, platform, new_user_count, dt
    JOIN ON：t1.dt = t5.dt AND t1.country_code = t5.country_code AND t1.campaign_id = t5.campaign_id AND t1.platform = t5.platform

  [LEFT] `refund`  别名 `t7`
    用到字段：country_code, campaign_id, platform, all_refund_amt, dt
    JOIN ON：t1.dt = t7.dt AND t1.country_code = t7.country_code AND t1.campaign_id = t7.campaign_id AND t1.platform = t7.platform

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `new_user_count` = `MAX(t5.new_user_count) AS new_user_count`
  - `new_user_pay_count` = `BITMAP_UNION_COUNT(BITMAP_OR(COALESCE(t1.new_order_unt, BITMAP_EMPTY()), COALESCE(t2.new_subscription_unt, BITMAP_EMPTY()))) AS new_user_pay_count`
  - `new_user_income_fix` = `COALESCE(MAX(t1.new_user_order), 0) + COALESCE(MAX(t2.new_user_subscription), 0) AS new_user_income_fix`
  - `new_user_order` = `MAX(t1.new_user_order) AS new_user_order`
  - `new_user_subscription` = `MAX(t2.new_user_subscription) AS new_user_subscription`
  - `new_ad_income_fix` = `MAX(t3.new_ad_income_fix) AS new_ad_income_fix`
  - `new_user_refund_subscription` = `MAX(t7.all_refund_amt) AS new_user_refund_subscription`
  - `all_income_fix` = `MAX(t4.all_income_fix) AS all_income_fix`
  - `all_order` = `MAX(t4.all_order) AS all_order`
  - `all_subscription` = `MAX(t4.all_subscription) AS all_subscription`
  - `all_ad_income_fix` = `MAX(t4.all_ad_income_fix) AS all_ad_income_fix`
  - `campaign_all_income_fix` = `COALESCE(MAX(t1.campaign_order), 0) + COALESCE(MAX(t2.campaign_subscription), 0) AS campaign_all_income_fix`
  - `campaign_order` = `MAX(t1.campaign_order) AS campaign_order`
  - `campaign_subscription` = `MAX(t2.campaign_subscription) AS campaign_subscription`
  - `campaign_ad_amt_fix` = `MAX(t3.campaign_ad_amt_fix) AS campaign_ad_amt_fix`

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dim.dim_bs_promotion_view | dim.dim_mg_distribution_team_view | campaign_match | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dim.dim_admob_amt_fix_rate_info | dwd.dwd_flow_app_event_all_view | ads.ads_wide_user_order_subscrible_ad_1d | dim.dim_mg_campaign_info_view | dim.dim_user_account_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | order_tb | subscription | ad | pay | user | refund