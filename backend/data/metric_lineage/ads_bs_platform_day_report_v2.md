# ads.ads_bs_platform_day_report_v2

## 业务说明

**定义**：平台每日综合经营报表，统计买量成本、流量及变现总收入。

**使用场景**：管理层及运营团队用于监控每日平台整体ROI，评估买量成本与广告/内购变现的盈利情况。


### 指标含义

- `spend` — 广告投放总花费金额
- `clicks` — 广告投放的总点击次数
- `impressions` — 广告投放的有效曝光总次数
- `gross_impressions` — 广告投放的原始总曝光次数
- `SUM(pv)` — 落地页或应用内页面的总浏览量
- `SUM(button_clicks)` — 页面核心按钮的总点击次数
- `all_income` — 平台总收入（总支付金额+总广告变现收入）
- `SUM(all_pay)` — 用户内购及订阅的总支付金额
- `SUM(all_ad_income)` — 平台展示广告获得的总变现收入
- `new_user_income` — 新用户产生的总收入（内购+广告变现）


### 过滤条件含义

- `a.ecpm > 0` → 仅统计产生实际价值的广告收益
- `is_stat_report = 1` → 仅取报表统计标识数据，避免重复
- `order_status IN (2, 5)` → 仅统计支付成功或已完成的有效订单
- `status IN (1, 2, 5)` → 仅统计生效或已支付的有效订阅


### 来源表作用

- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户维度的广告变现收入
- `dim.dim_user_account_view` — 提供用户国家、平台等基础属性
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告匹配与报表统计标识
- `dim.dim_admob_amt_fix_rate_info` — 提供Admob广告收入的汇率修正比例
- `dim.dim_white_device_view` — 标识测试设备用于排除测试数据
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买的支付数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户连续订阅的支付数据
- `dwm.dwm_user_wide_active_1d` — 提供每日活跃用户基础数据
- `dwm.dwm_ad_advert_place_cost_1d` — 提供买量投放的广告成本花费
- `dwm.dwm_ad_click_ad_lp_1h` — 提供落地页的点击与浏览流量数据

---

文件：ads/ads_bs_platform_day_report_v2.sql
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
    用到字段：platform, country_code, user_id, device_code, dt, pay_amt, pay_net_amt, order_status, status

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：device_code, user_id, dt, pay_amt, pay_net_amt, order_status, status

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, dt, pay_amt, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, dt, pay_amt, pay_net_amt, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

### CTE: active_data

  [MAIN] `dwm.dwm_user_wide_active_1d`  别名 `a`
    用到字段：dt, user_id
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, platform, user_id
    过滤条件：WHERE a.dt = '${date_var}'

### CTE: cost_spend

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`  别名 `a`
    用到字段：dt, country_code, platform, cost_amt, click_cnt, gross_impress_cnt, impress_cnt
    过滤条件：WHERE dt = '${date_var}'

### CTE: lp_click

  [MAIN] `dwm.dwm_ad_click_ad_lp_1h`
    用到字段：dt, country_code, platform, pv_cnt, click_cnt
    过滤条件：WHERE dt = '${date_var}'

### CTE: order_data

  [MAIN] `dim.dim_user_account_view`  别名 `a`
    用到字段：dt, country_code, platform, user_id
    过滤条件：WHERE a.dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `fix_ad_data`  别名 `a1`
    用到字段：dt, country_code, platform

  [LEFT] `pay_amt`  别名 `a2`
    用到字段：dt, country_code, platform
    JOIN ON：a1.dt = a2.dt AND a1.country_code = a2.country_code AND a1.platform = a2.platform

  [LEFT] `active_data`  别名 `a3`
    用到字段：dt, country_code, platform
    JOIN ON：a1.dt = a3.dt AND a1.country_code = a3.country_code AND a1.platform = a3.platform

  [LEFT] `cost_spend`  别名 `a4`
    用到字段：dt, country_code, platform
    JOIN ON：a1.dt = a4.dt AND a1.country_code = a4.country_code AND a1.platform = a4.platform

  [LEFT] `lp_click`  别名 `a5`
    用到字段：dt, country_code, platform
    JOIN ON：a1.dt = a5.dt AND a1.country_code = a5.country_code AND a1.platform = a5.platform

  [LEFT] `order_data`  别名 `a6`
    用到字段：dt, country_code, platform
    JOIN ON：a1.dt = a6.dt AND a1.country_code = a6.country_code AND a1.platform = a6.platform

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `spend` = `SUM(COALESCE(spend, 0)) AS spend`
  - `clicks` = `SUM(COALESCE(clicks, 0)) AS clicks`
  - `impressions` = `SUM(COALESCE(impressions, 0)) AS impressions`
  - `gross_impressions` = `SUM(COALESCE(gross_impressions, 0)) AS gross_impressions`
  - `SUM(pv) /*  sum(spend_net), */` = `SUM(pv) /*  sum(spend_net), */`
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
  - `SUM(all_order) /*  sum(new_user_ad_count), */ /*  sum(user_a` = `SUM(all_order) /*  sum(new_user_ad_count), */ /*  sum(user_ad_count), */`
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

**全部来源表**：dwm.dwm_ad_user_ad_revenue_1d | dim.dim_user_account_view | dwd.dwd_ad_bs_ad_match_view | ad_amt_data | dim.dim_admob_amt_fix_rate_info | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_user_wide_active_1d | dwm.dwm_ad_advert_place_cost_1d | dwm.dwm_ad_click_ad_lp_1h | fix_ad_data | pay_amt | active_data | cost_spend | lp_click | order_data