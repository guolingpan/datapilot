# ads.ads_bs_day_report_v2

## 业务说明

**定义**：每日买量投放与变现（广告+内购）的综合ROI及流量转化报表。

**使用场景**：投放优化师与商业化团队使用。用于评估各渠道买量成本、广告变现及用户付费的综合ROI，指导投放预算分配。


### 指标含义

- `SUM(spend)` — 总消耗金额（买量总成本）
- `SUM(spend_net)` — 净消耗金额（扣除返点等后的成本）
- `SUM(clicks)` — 广告点击总次数
- `SUM(impressions)` — 广告有效曝光总次数
- `SUM(gross_impressions)` — 广告粗曝光总次数（含未过滤曝光）
- `SUM(pv)` — 落地页或应用内页面浏览总次数
- `SUM(button_clicks)` — 页面按钮点击总次数
- `all_income` — 总收入（用户付费+广告变现收入）
- `SUM(all_pay)` — 用户总付费金额（内购及订阅）
- `SUM(all_ad_income)` — 广告变现总收入


### 过滤条件含义

- `a.ecpm > 0` → 仅统计产生实际广告价值的收益数据
- `is_stat_report = 1` → 保留符合统计口径的唯一归因记录
- `order_status IN (2, 5)` → 仅统计已支付成功或已完成的订单
- `status IN (1, 2, 5)` → 仅统计生效中或已成功扣款的订阅


### 来源表作用

- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户每日广告变现收益明细
- `dim.dim_user_account_view` — 提供用户账号基础属性及画像
- `dwd.dwd_ad_bs_ad_match_view` — 提供买量广告与用户的归因匹配关系
- `dim.dim_admob_amt_fix_rate_info` — 提供AdMob广告收益的校准比例
- `dim.dim_white_device_view` — 用于识别和过滤内部测试白名单设备
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买订单的支付金额
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅扣款的支付金额
- `dwm.dwm_user_wide_active_1d` — 提供每日活跃用户明细数据
- `dwm.dwm_ad_advert_place_cost_1d` — 提供各广告位的每日买量消耗成本
- `dwm.dwm_ad_click_ad_lp_1h` — 提供落地页的点击与浏览转化数据

---

文件：ads/ads_bs_day_report_v2.sql
层级：ads

## CTE 血缘

### CTE: ad_amt_data

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `a`
    用到字段：dt, ad_unit_id, reg_tm, ecpm, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, platform, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1 /* =1 只保证只会有一条数据 */

### CTE: fix_ad_data

  [MAIN] `ad_amt_data`  别名 `ad`
    用到字段：dt, ad_unit_id, country_code, reg_tm, platform, campaign_id, ad_amt, ad_unt, ad_new_amt, ad_new_unt

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：rate, country_code, dt, ad_unit

### CTE: pay_amt

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, campaign_id, device_code, dt, pay_net_amt, pay_amt, is_stat_report, order_status, status

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：user_id, campaign_id, device_code, dt, pay_net_amt, pay_amt, is_stat_report, order_status, status

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1 /* =1 只保证只会有一条数据 */

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, dt, pay_net_amt, pay_amt, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, dt, pay_amt, pay_net_amt, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

### CTE: active_data

  [MAIN] `dwm.dwm_user_wide_active_1d`  别名 `a`
    用到字段：dt, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1 /* 只保证只会有一条数据 */

### CTE: cost_spend

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`  别名 `a`
    用到字段：dt, country_code, campaign_id, cost_amt, cost_net_amt, click_cnt, gross_impress_cnt, impress_cnt, campaign_name, lst_update_time
    过滤条件：WHERE dt = '${date_var}'

### CTE: lp_click

  [MAIN] `dwm.dwm_ad_click_ad_lp_1h`
    用到字段：dt, country_code, campaign_id, pv_cnt, click_cnt
    过滤条件：WHERE dt = '${date_var}'

### CTE: order_data

  [MAIN] `dim.dim_user_account_view`  别名 `a`
    用到字段：dt, country_code, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1 /* 只保证只会有一条数据 */

### CTE: subscr_data

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `a`
    用到字段：dt, user_id, campaign_id, status, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.status IN (4, 5)

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, campaign_id, device_code, is_stat_report, dt
    过滤条件：WHERE a.dt = '${date_var}' AND a.status IN (4, 5)

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：user_id, campaign_id, device_code, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.status IN (4, 5)

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1 /* 只保证只会有一条数据 */

## 最终 SELECT 血缘

  [MAIN] `fix_ad_data`  别名 `a1`
    用到字段：dt, country_code, campaign_id

  [LEFT] `pay_amt`  别名 `a2`
    用到字段：dt, country_code, campaign_id
    JOIN ON：a1.dt = a2.dt AND a1.country_code = a2.country_code AND a1.campaign_id = a2.campaign_id

  [LEFT] `active_data`  别名 `a3`
    用到字段：dt, country_code, campaign_id
    JOIN ON：a1.dt = a3.dt AND a1.country_code = a3.country_code AND a1.campaign_id = a3.campaign_id

  [LEFT] `cost_spend`  别名 `a4`
    用到字段：dt, country_code, campaign_id
    JOIN ON：a1.dt = a4.dt AND a1.country_code = a4.country_code AND a1.campaign_id = a4.campaign_id

  [LEFT] `lp_click`  别名 `a5`
    用到字段：dt, country_code, campaign_id
    JOIN ON：a1.dt = a5.dt AND a1.country_code = a5.country_code AND a1.campaign_id = a5.campaign_id

  [LEFT] `order_data`  别名 `a6`
    用到字段：dt, country_code, campaign_id
    JOIN ON：a1.dt = a6.dt AND a1.country_code = a6.country_code AND a1.campaign_id = a6.campaign_id

  [LEFT] `subscr_data`  别名 `a7`
    用到字段：dt, country_code, campaign_id
    JOIN ON：a1.dt = a7.dt AND a1.country_code = a7.country_code AND a1.campaign_id = a7.campaign_id

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `SUM(spend)` = `SUM(spend)`
  - `SUM(spend_net)` = `SUM(spend_net)`
  - `SUM(clicks)` = `SUM(clicks)`
  - `SUM(impressions)` = `SUM(impressions)`
  - `SUM(gross_impressions)` = `SUM(gross_impressions)`
  - `SUM(pv)` = `SUM(pv)`
  - `SUM(button_clicks)` = `SUM(button_clicks)`
  - `all_income` = `COALESCE(SUM(all_pay), 0) + COALESCE(SUM(all_ad_income), 0) AS all_income`
  - `SUM(all_pay)` = `SUM(all_pay)`
  - `SUM(all_ad_income)` = `SUM(all_ad_income)`
  - `new_user_income` = `COALESCE(SUM(new_user_pay), 0) + COALESCE(SUM(new_ad_income), 0) AS new_user_income`
  - `SUM(new_user_pay)` = `SUM(new_user_pay)`
  - `SUM(new_ad_income)` = `SUM(new_ad_income)`
  - `SUM(new_user_count)` = `SUM(new_user_count)`
  - `SUM(new_user_pay_count)` = `SUM(new_user_pay_count)`
  - `SUM(pay_user_count)` = `SUM(pay_user_count)`
  - `SUM(active_user_count)` = `SUM(active_user_count)`
  - `MAX(cost_update_time)` = `MAX(cost_update_time)`
  - `SUM(new_user_ad_count)` = `SUM(new_user_ad_count)`
  - `SUM(user_ad_count)` = `SUM(user_ad_count)`
  - `SUM(all_order)` = `SUM(all_order)`
  - `SUM(all_subscription)` = `SUM(all_subscription)`
  - `SUM(new_user_order)` = `SUM(new_user_order)`
  - `SUM(new_user_subscription)` = `SUM(new_user_subscription)`
  - `SUM(order_user_count)` = `SUM(order_user_count)`
  - `SUM(subscription_user_count)` = `SUM(subscription_user_count)`
  - `SUM(new_user_order_count)` = `SUM(new_user_order_count)`
  - `SUM(new_user_subscription_count)` = `SUM(new_user_subscription_count)`
  - `all_income_fix` = `COALESCE(SUM(all_pay), 0) + COALESCE(SUM(all_ad_income_fix), 0) AS all_income_fix`
  - `SUM(all_ad_income_fix)` = `SUM(all_ad_income_fix)`
  - `new_user_income_fix` = `COALESCE(SUM(new_user_pay), 0) + COALESCE(SUM(new_ad_income_fix), 0) AS new_user_income_fix`
  - `SUM(new_ad_income_fix)` = `SUM(new_ad_income_fix)`
  - `SUM(all_subscription_net)` = `SUM(all_subscription_net)`
  - `SUM(new_user_subscription_net)` = `SUM(new_user_subscription_net)`
  - `SUM(subscription_refund_count)` = `SUM(subscription_refund_count)`
  - `SUM(new_user_subscription_refund_count)` = `SUM(new_user_subscription_refund_count)`
  - `SUM(pay_net_amt)` = `SUM(pay_net_amt)`
  - `SUM(new_user_pay_net_amt)` = `SUM(new_user_pay_net_amt)`

**全部来源表**：dwm.dwm_ad_user_ad_revenue_1d | dim.dim_user_account_view | dwd.dwd_ad_bs_ad_match_view | ad_amt_data | dim.dim_admob_amt_fix_rate_info | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_user_wide_active_1d | dwm.dwm_ad_advert_place_cost_1d | dwm.dwm_ad_click_ad_lp_1h | fix_ad_data | pay_amt | active_data | cost_spend | lp_click | order_data | subscr_data