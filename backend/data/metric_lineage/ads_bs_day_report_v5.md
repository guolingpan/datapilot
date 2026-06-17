# ads.ads_bs_day_report_v5

## 业务说明

**定义**：统计每日广告投放消耗、转化及各渠道收入的综合业务日报表。

**使用场景**：供市场投放和运营人员使用，用于评估每日广告投放ROI、监控营收与获客成本，辅助调整投放策略。


### 指标含义

- `spend` — 广告投放总消耗金额
- `clicks` — 广告总点击次数
- `impressions` — 广告有效曝光次数
- `gross_impressions` — 广告总曝光次数（含无效或重复）
- `pv` — 广告落地页或活动页面的浏览次数
- `button_clicks` — 页面内转化按钮的点击次数
- `all_income` — 整体业务总收入（含内购、订阅、广告等）
- `all_pay` — 用户总支付金额
- `all_ad_income` — 广告变现产生的总收入
- `new_user_income` — 当日新注册用户产生的总收入


### 过滤条件含义

- `WHERE is_match = 1` → 仅统计成功匹配归因的广告数据


### 来源表作用

- `ads.ads_wide_user_order_subscrible_ad_v5_1d` — 提供用户订单、订阅及广告变现收入数据
- `dim.dim_user_account_view` — 提供用户基础属性及账户维度信息
- `dwm.dwm_user_wide_active_1d` — 提供用户每日活跃行为数据
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因与匹配明细数据
- `ads.ads_wide_user_create_v5_1d` — 提供每日新注册/新增用户数据
- `dwm.dwm_ad_click_ad_lp_1h` — 提供广告落地页的浏览与点击转化数据
- `dwm.dwm_ad_advert_place_cost_v5_1d` — 提供各广告位的投放成本与消耗数据

---

文件：ads/ads_bs_day_report_v5.sql
层级：ads

## CTE 血缘

### CTE: pay_info

  [MAIN] `ads.ads_wide_user_order_subscrible_ad_v5_1d`  别名 `a`
    用到字段：campaign_id_v5, platform, subscription_net_amt, new_user_subscription_net_amt, order_net_amt, new_user_order_net_amt, ad_amt, ad_amt_fix, new_user_ad_amt, new_user_ad_amt_fix, all_income_amt, new_user_all_income_amt, all_income_fix_amt, new_user_all_income_fix, user_id, dt, order_amt, subscription_amt, new_user_order_amt, new_user_subscription_amt, order_cnt, subscription_cnt, new_user_order_cnt, new_user_subscription_cnt, ad_cnt, new_user_ad_cnt, refund_subscription_cnt, new_user_refund_subscription_cnt
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, subscription_net_amt, new_user_subscription_net_amt, order_net_amt, new_user_order_net_amt, ad_amt, ad_amt_fix, new_user_ad_amt, new_user_ad_amt_fix, all_income_amt, new_user_all_income_amt, all_income_fix_amt, new_user_all_income_fix, user_id, order_amt, subscription_amt, new_user_order_amt, new_user_subscription_amt, order_cnt, subscription_cnt, new_user_order_cnt, new_user_subscription_cnt, ad_cnt, new_user_ad_cnt, refund_subscription_cnt, new_user_refund_subscription_cnt
    过滤条件：WHERE a.dt = '${date_var}'

### CTE: active

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, id, campaign_id, short_play_code, dt, is_match, is_valid_report_v5, create_time

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt
    过滤条件：WHERE dt = TO_DATE('${date_var}')

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：id, user_id, campaign_id, short_play_code, is_match, create_time
    过滤条件：WHERE is_match = 1

### CTE: user_create

  [MAIN] `ads.ads_wide_user_create_v5_1d`
    用到字段：campaign_id_v5, platform, dt, country_code, user_id, match_id
    过滤条件：WHERE dt = '${date_var}'

### CTE: ad_click

  [MAIN] `dwm.dwm_ad_click_ad_lp_1h`  别名 `t`
    用到字段：country_code, campaign_id, platform, pv_cnt, click_cnt, dt
    过滤条件：WHERE t.dt = '${date_var}'

### CTE: cost

  [MAIN] `dwm.dwm_ad_advert_place_cost_v5_1d`
    用到字段：country_code, campaign_id, platform, cost_amt, cost_net_amt, click_cnt, gross_impress_cnt, impress_cnt, lst_update_time, dt
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `pay_info`  别名 `t1`
    用到字段：country_code, platform, pay_unt, order_unt, sub_unt, new_pay_unt, new_order_unt, new_subscription_unt, ad_unt, new_ad_unt, refund_unt, new_refund_unt, campaign_id_v5, all_income, all_pay, all_ad_income, new_user_income, new_user_pay, new_ad_income, new_user_pay_count, pay_user_count, new_user_ad_count, user_ad_count, all_order, all_subscription, all_subscription_net, new_user_order, new_user_subscription, new_user_subscription_net, order_user_count, subscription_user_count, new_user_order_count, new_user_subscription_count, all_income_fix, all_ad_income_fix, new_user_income_fix, new_ad_income_fix, subscription_refund_count, new_user_subscription_refund_count, pay_net_amt, new_user_pay_net_amt

  [LEFT] `active`  别名 `t3`
    用到字段：country_code, platform, campaign_id_v5, active_user_count
    JOIN ON：t1.country_code = t3.country_code AND t1.campaign_id_v5 = t3.campaign_id_v5 AND t1.platform = t3.platform

  [LEFT] `user_create`  别名 `t4`
    用到字段：country_code, platform, new_unt, campaign_id_v5, new_user_count
    JOIN ON：t1.country_code = t4.country_code AND t1.campaign_id_v5 = t4.campaign_id_v5 AND t1.platform = t4.platform

  [LEFT] `ad_click`  别名 `t6`
    用到字段：country_code, platform, campaign_id_v5, pv, button_clicks
    JOIN ON：t1.country_code = t6.country_code AND t1.campaign_id_v5 = t6.campaign_id_v5 AND t1.platform = t6.platform

  [LEFT] `cost`  别名 `t9`
    用到字段：country_code, platform, campaign_id_v5, spend, clicks, impressions, gross_impressions, spend_net
    JOIN ON：t1.country_code = t9.country_code AND t1.campaign_id_v5 = t9.campaign_id_v5 AND t1.platform = t9.platform

**分组维度**：1 / 2 / 3 / 4 / 5

**输出指标（聚合）**：
  - `spend` = `COALESCE(MAX(t9.spend), 0) AS spend`
  - `clicks` = `COALESCE(MAX(t9.clicks), 0) AS clicks`
  - `impressions` = `COALESCE(MAX(t9.impressions), 0) AS impressions`
  - `gross_impressions` = `COALESCE(MAX(t9.gross_impressions), 0) AS gross_impressions`
  - `pv` = `COALESCE(MAX(t6.pv), 0) AS pv`
  - `button_clicks` = `COALESCE(MAX(t6.button_clicks), 0) AS button_clicks`
  - `all_income` = `COALESCE(MAX(t1.all_income), 0) AS all_income`
  - `all_pay` = `COALESCE(MAX(t1.all_pay), 0) AS all_pay`
  - `all_ad_income` = `COALESCE(MAX(t1.all_ad_income), 0) AS all_ad_income`
  - `new_user_income` = `COALESCE(MAX(t1.new_user_income), 0) AS new_user_income`
  - `new_user_pay` = `COALESCE(MAX(t1.new_user_pay), 0) AS new_user_pay`
  - `new_ad_income` = `COALESCE(MAX(t1.new_ad_income), 0) AS new_ad_income`
  - `new_user_count` = `COALESCE(MAX(t4.new_user_count), 0) AS new_user_count`
  - `new_user_pay_count` = `COALESCE(MAX(t1.new_user_pay_count), 0) AS new_user_pay_count`
  - `pay_user_count` = `COALESCE(MAX(t1.pay_user_count), 0) AS pay_user_count`
  - `active_user_count` = `COALESCE(MAX(t3.active_user_count), 0) AS active_user_count`
  - `new_user_ad_count` = `COALESCE(MAX(t1.new_user_ad_count), 0) AS new_user_ad_count`
  - `user_ad_count` = `COALESCE(MAX(t1.user_ad_count), 0) AS user_ad_count`
  - `all_order` = `COALESCE(MAX(t1.all_order), 0) AS all_order`
  - `all_subscription` = `COALESCE(MAX(t1.all_subscription), 0) AS all_subscription`
  - `all_subscription_net` = `COALESCE(MAX(t1.all_subscription_net), 0) AS all_subscription_net`
  - `new_user_order` = `COALESCE(MAX(t1.new_user_order), 0) AS new_user_order`
  - `new_user_subscription` = `COALESCE(MAX(t1.new_user_subscription), 0) AS new_user_subscription`
  - `new_user_subscription_net` = `COALESCE(MAX(t1.new_user_subscription_net), 0) AS new_user_subscription_net`
  - `order_user_count` = `COALESCE(MAX(t1.order_user_count), 0) AS order_user_count`
  - `subscription_user_count` = `COALESCE(MAX(t1.subscription_user_count), 0) AS subscription_user_count`
  - `new_user_order_count` = `COALESCE(MAX(t1.new_user_order_count), 0) AS new_user_order_count`
  - `new_user_subscription_count` = `COALESCE(MAX(t1.new_user_subscription_count), 0) AS new_user_subscription_count`
  - `all_income_fix` = `COALESCE(MAX(t1.all_income_fix), 0) AS all_income_fix`
  - `all_ad_income_fix` = `COALESCE(MAX(t1.all_ad_income_fix), 0) AS all_ad_income_fix`
  - `new_user_income_fix` = `COALESCE(MAX(t1.new_user_income_fix), 0) AS new_user_income_fix`
  - `new_ad_income_fix` = `COALESCE(MAX(t1.new_ad_income_fix), 0) AS new_ad_income_fix`
  - `subscription_refund_count` = `COALESCE(MAX(t1.subscription_refund_count), 0) AS subscription_refund_count`
  - `new_user_subscription_refund_count` = `COALESCE(MAX(t1.new_user_subscription_refund_count), 0) AS new_user_subscription_refund_count`
  - `spend_net` = `COALESCE(MAX(t9.spend_net), 0) AS spend_net`
  - `dau` = `BITMAP_UNION(dau) AS dau`
  - `pay_net_amt` = `COALESCE(MAX(t1.pay_net_amt), 0) AS pay_net_amt`
  - `ew_user_pay_net_amt` = `COALESCE(MAX(t1.new_user_pay_net_amt), 0) AS ew_user_pay_net_amt`
  - `pay_unt` = `BITMAP_UNION(t1.pay_unt) AS pay_unt`
  - `order_unt` = `BITMAP_UNION(t1.order_unt) AS order_unt`
  - `sub_unt` = `BITMAP_UNION(t1.sub_unt) AS sub_unt`
  - `new_unt` = `BITMAP_UNION(t4.new_unt) AS new_unt`
  - `new_pay_unt` = `BITMAP_UNION(t1.new_pay_unt) AS new_pay_unt`
  - `new_order_unt` = `BITMAP_UNION(t1.new_order_unt) AS new_order_unt`
  - `new_subscription_unt` = `BITMAP_UNION(t1.new_subscription_unt) AS new_subscription_unt`
  - `ad_unt` = `BITMAP_UNION(t1.ad_unt) AS ad_unt`
  - `new_ad_unt` = `BITMAP_UNION(t1.new_ad_unt) AS new_ad_unt`
  - `refund_unt` = `BITMAP_UNION(t1.refund_unt) AS refund_unt`
  - `new_refund_unt` = `BITMAP_UNION(t1.new_refund_unt) AS new_refund_unt`

**全部来源表**：ads.ads_wide_user_order_subscrible_ad_v5_1d | dim.dim_user_account_view | dwm.dwm_user_wide_active_1d | dwd.dwd_ad_bs_ad_match_view | ads.ads_wide_user_create_v5_1d | dwm.dwm_ad_click_ad_lp_1h | dwm.dwm_ad_advert_place_cost_v5_1d | pay_info | active | user_create | ad_click | cost