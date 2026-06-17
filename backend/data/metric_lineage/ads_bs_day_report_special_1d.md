# ads.ads_bs_day_report_special_1d

## 业务说明

**定义**：每日广告投放与变现综合报表，用于分析各渠道ROI及变现情况。

**使用场景**：投放优化师和商业化团队使用，用于评估广告投放ROI、监控内购与广告变现收入，指导投放策略调整。


### 指标含义

- `spend` — 广告投放总消耗金额
- `clicks` — 广告投放总点击次数
- `impressions` — 广告有效曝光次数
- `gross_impressions` — 广告总毛曝光次数（含无效）
- `pv` — 落地页或应用内页面浏览量
- `button_clicks` — 页面内核心按钮点击次数
- `all_income` — 整体总收入（内购支付+广告变现）
- `all_pay` — 用户内购支付总金额
- `all_ad_income` — 广告变现总收入
- `new_user_income` — 新增用户带来的总收入（内购+广告）


### 过滤条件含义

- `WHERE d.device_code IS NULL AND d.user_id IS NULL` → 排除内部测试白名单设备和用户
- `is_valid_report_v3 = 1` → 仅统计V3版本有效报表数据
- `order_status IN (2, 5)` → 仅统计已支付或已完成的有效订单
- `status IN (1, 2, 5)` → 仅统计生效或已支付的订阅记录
- `ecpm > 0` → 仅统计产生实际收益的广告展示
- `NOT campaign_id IS NULL` → 仅统计有关联广告计划的买量用户
- `is_match = 1` → 仅统计归因匹配成功的记录
- `b.campaign_id IS NULL` → 筛选无广告计划关联的自然量用户


### 来源表作用

- `dim.dim_user_account_view` — 提供用户基础属性与账号信息
- `dim.dim_white_device_view` — 用于过滤内部测试白名单设备
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因与买量匹配明细
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买订单收入数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅内购收入数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户看广告产生的变现收益
- `dim.dim_admob_amt_fix_rate_info` — 提供广告汇率转换信息
- `dwm.dwm_user_wide_event_all_1d` — 提供用户活跃与行为事件基础数据

---

文件：ads/ads_bs_day_report_special_1d.sql
层级：ads

## CTE 血缘

### CTE: tmp_bs_day_report_v3_t1

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, dollar, order_dollar, subscription_dollar, user_id, dt, platform, ad_match_id, pay_net_amt, device_code, pay_amt, create_time, campaign_id, is_valid_report_v3, order_status, status
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：dollar, order_dollar, subscription_dollar, user_id, device_code, dt, platform, ad_match_id, pay_net_amt, pay_amt, campaign_id, is_valid_report_v3, order_status, status
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, dt, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, dt, platform, ad_match_id, pay_net_amt, pay_amt, campaign_id, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5) /* and user_id =10704113 */

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, dt, platform, ad_match_id, pay_amt, pay_net_amt, campaign_id, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5) /* and user_id =10704113 */

### CTE: tmp_bs_day_report_v3_t2

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `air`
    用到字段：rate, user_id, create_time, ad_unit, dt, country_code, ecpm, is_valid_report_v3, campaign_id

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, ecpm
    过滤条件：WHERE dt = '${date_var}' AND ecpm > 0

  [MAIN] `dim.dim_user_account_view`
    用到字段：user_id, create_time, country_code

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, create_time, is_valid_report_v3, campaign_id
    过滤条件：WHERE CAST(create_time AS DATE) = '${date_var}' AND NOT campaign_id IS NULL AND campaign_id <> '' AND is_valid_report_v3 = 1

### CTE: tmp_active_user

  [MAIN] `dwm.dwm_user_wide_event_all_1d`  别名 `a`
    用到字段：dt, user_id, platform, country_code, id, campaign_id, short_play_code, ro, is_match, is_valid_report_v3, create_time
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, id, campaign_id, short_play_code, ro, is_match, is_valid_report_v3, create_time, dt
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, is_match, id
    过滤条件：WHERE is_match /* is_merge = 2 and */ = 1

### CTE: tmp_bs_day_report_v3_t3

  [MAIN] `tmp_active_user`
    用到字段：platform, country_code, campaign_id, dt, user_id
    过滤条件：WHERE dt = '${date_var}'

### CTE: dau_bitmap

  [MAIN] `tmp_active_user`
    用到字段：platform, country_code, campaign_id, user_id, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: tmp_bs_day_report_v3_t4

  [MAIN] `dim.dim_user_account_view`  别名 `a`
    用到字段：country_code, platform, user_id, dt
    过滤条件：WHERE a.dt = '${date_var}' AND b.campaign_id IS NULL

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `b`
    用到字段：campaign_id, user_id, dt
    过滤条件：WHERE a.dt = '${date_var}' AND b.campaign_id IS NULL

### CTE: tmp_bs_day_report_v3_t5

  [MAIN] `dim.dim_user_account_view`  别名 `a`
    用到字段：country_code, platform, user_id
    过滤条件：WHERE b.dt = '${date_var}' AND NOT b.campaign_id IS NULL

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `b`
    用到字段：campaign_id, user_id, is_valid_report_v3, dt
    过滤条件：WHERE b.dt = '${date_var}' AND NOT b.campaign_id IS NULL

### CTE: tmp_bs_day_report_v3_t6

  [MAIN] `dwm.dwm_ad_click_ad_lp_1h`  别名 `t`
    用到字段：platform, country_code, campaign_id, pv_cnt, click_cnt, dt
    过滤条件：WHERE t.dt = '${date_var}'

### CTE: tmp_bs_day_report_v3_t9

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`
    用到字段：country_code, campaign_id, platform, cost_amt, cost_net_amt, click_cnt, gross_impress_cnt, impress_cnt, lst_update_time, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: tmp_bs_day_report_v3_t10

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, dt, campaign_id, platform, ad_match_id, device_code, create_time, status, is_valid_report_v3
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：dt, user_id, campaign_id, platform, ad_match_id, device_code, create_time, status, is_valid_report_v3
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, campaign_id, platform, ad_match_id, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (5)

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, create_time, is_valid_report_v3, campaign_id
    过滤条件：WHERE CAST(create_time AS DATE) = '${date_var}' AND NOT campaign_id IS NULL AND campaign_id <> '' AND is_valid_report_v3 = 1

## 最终 SELECT 血缘

  [MAIN] `tmp_bs_day_report_v3_t1`  别名 `t1`
    用到字段：country_code, platform, pay_unt, order_unt, sub_unt, new_pay_unt, new_order_unt, new_subscription_unt, campaign_id, all_pay, new_user_pay, new_user_pay_count, pay_user_count, all_order, all_subscription, all_subscription_net, new_user_order, new_user_subscription, new_user_subscription_net, order_user_count, subscription_user_count, new_user_order_count, new_user_subscription_count, pay_net_amt, new_user_pay_net_amt

  [LEFT] `tmp_bs_day_report_v3_t2`  别名 `t2`
    用到字段：country_code, platform, ad_unt, new_ad_unt, campaign_id, all_ad_income, new_ad_income, new_user_ad_count, user_ad_count, all_ad_income_fix, new_ad_income_fix
    JOIN ON：t1.country_code = t2.country_code AND t1.campaign_id = t2.campaign_id AND t1.platform = t2.platform

  [LEFT] `tmp_bs_day_report_v3_t3`  别名 `t3`
    用到字段：country_code, platform, campaign_id, active_user_count
    JOIN ON：t1.country_code = t3.country_code AND t1.campaign_id = t3.campaign_id AND t1.platform = t3.platform

  [LEFT] `tmp_bs_day_report_v3_t4`  别名 `t4`
    用到字段：country_code, platform, campaign_id, new_user_count, new_natur_unt
    JOIN ON：t1.country_code = t4.country_code AND t1.campaign_id = t4.campaign_id AND t1.platform = t4.platform

  [LEFT] `tmp_bs_day_report_v3_t5`  别名 `t5`
    用到字段：country_code, platform, campaign_id, new_user_count, new_camp_unt
    JOIN ON：t1.country_code = t5.country_code AND t1.campaign_id = t5.campaign_id AND t1.platform = t5.platform

  [LEFT] `tmp_bs_day_report_v3_t6`  别名 `t6`
    用到字段：country_code, platform, campaign_id, pv, button_clicks
    JOIN ON：t1.country_code = t6.country_code AND t1.campaign_id = t6.campaign_id AND t1.platform = t6.platform

  [LEFT] `tmp_bs_day_report_v3_t9`  别名 `t9`
    用到字段：country_code, platform, campaign_id, spend, clicks, impressions, gross_impressions, spend_net
    JOIN ON：t1.country_code = t9.country_code AND t1.campaign_id = t9.campaign_id AND t1.platform = t9.platform

  [LEFT] `tmp_bs_day_report_v3_t10`  别名 `t10`
    用到字段：country_code, platform, refund_unt, new_refund_unt, campaign_id, subscription_refund_count, new_user_subscription_refund_count
    JOIN ON：t1.country_code = t10.country_code AND t1.campaign_id = t10.campaign_id AND t1.platform = t10.platform

  [LEFT] `dau_bitmap`  别名 `db`
    用到字段：country_code, platform, campaign_id
    JOIN ON：t1.country_code = db.country_code AND t1.campaign_id = db.campaign_id AND t1.platform = db.platform

**分组维度**：1 / 2 / 3 / 4 / 5

**输出指标（聚合）**：
  - `spend` = `COALESCE(MAX(t9.spend), 0) AS spend`
  - `clicks` = `COALESCE(MAX(t9.clicks), 0) AS clicks`
  - `impressions` = `COALESCE(MAX(t9.impressions), 0) AS impressions`
  - `gross_impressions` = `COALESCE(MAX(t9.gross_impressions), 0) AS gross_impressions`
  - `pv` = `COALESCE(MAX(t6.pv), 0) AS pv`
  - `button_clicks` = `COALESCE(MAX(t6.button_clicks), 0) AS button_clicks`
  - `all_income` = `COALESCE(MAX(t1.all_pay), 0) + COALESCE(MAX(t2.all_ad_income), 0) AS all_income`
  - `all_pay` = `COALESCE(MAX(t1.all_pay), 0) AS all_pay`
  - `all_ad_income` = `COALESCE(MAX(t2.all_ad_income), 0) AS all_ad_income`
  - `new_user_income` = `COALESCE(MAX(t1.new_user_pay), 0) + COALESCE(MAX(t2.new_ad_income), 0) AS new_user_income`
  - `new_user_pay` = `COALESCE(MAX(t1.new_user_pay), 0) AS new_user_pay`
  - `new_ad_income` = `COALESCE(MAX(t2.new_ad_income), 0) AS new_ad_income`
  - `new_user_count` = `COALESCE(MAX(t4.new_user_count), 0) + COALESCE(MAX(t5.new_user_count), 0) AS new_user_count`
  - `new_user_pay_count` = `COALESCE(MAX(t1.new_user_pay_count), 0) AS new_user_pay_count`
  - `pay_user_count` = `COALESCE(MAX(t1.pay_user_count), 0) AS pay_user_count`
  - `active_user_count` = `COALESCE(MAX(t3.active_user_count), 0) AS active_user_count`
  - `new_user_ad_count` = `COALESCE(MAX(t2.new_user_ad_count), 0) AS new_user_ad_count`
  - `user_ad_count` = `COALESCE(MAX(t2.user_ad_count), 0) AS user_ad_count`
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
  - `all_income_fix` = `COALESCE(MAX(t1.all_pay), 0) + COALESCE(MAX(t2.all_ad_income_fix), 0) AS all_income_fix`
  - `all_ad_income_fix` = `COALESCE(MAX(t2.all_ad_income_fix), 0) AS all_ad_income_fix`
  - `new_user_income_fix` = `COALESCE(MAX(t1.new_user_pay), 0) + COALESCE(MAX(t2.new_ad_income_fix), 0) AS new_user_income_fix`
  - `new_ad_income_fix` = `COALESCE(MAX(t2.new_ad_income_fix), 0) AS new_ad_income_fix`
  - `subscription_refund_count` = `COALESCE(MAX(t10.subscription_refund_count), 0) AS subscription_refund_count`
  - `new_user_subscription_refund_count` = `COALESCE(MAX(t10.new_user_subscription_refund_count), 0) AS new_user_subscription_refund_count`
  - `spend_net` = `COALESCE(MAX(t9.spend_net), 0) AS spend_net`
  - `dau` = `BITMAP_UNION(dau) AS dau`
  - `pay_net_amt` = `COALESCE(MAX(t1.pay_net_amt), 0) AS pay_net_amt`
  - `ew_user_pay_net_amt` = `COALESCE(MAX(t1.new_user_pay_net_amt), 0) AS ew_user_pay_net_amt`
  - `pay_unt` = `BITMAP_UNION(t1.pay_unt) AS pay_unt`
  - `order_unt` = `BITMAP_UNION(t1.order_unt) AS order_unt`
  - `sub_unt` = `BITMAP_UNION(t1.sub_unt) AS sub_unt`
  - `new_unt` = `BITMAP_UNION(BITMAP_OR(COALESCE(t4.new_natur_unt, BITMAP_EMPTY()), COALESCE(t5.new_camp_unt, BITMAP_EMPTY()))) AS new_unt`
  - `new_pay_unt` = `BITMAP_UNION(t1.new_pay_unt) AS new_pay_unt`
  - `new_order_unt` = `BITMAP_UNION(t1.new_order_unt) AS new_order_unt`
  - `new_subscription_unt` = `BITMAP_UNION(t1.new_subscription_unt) AS new_subscription_unt`
  - `ad_unt` = `BITMAP_UNION(t2.ad_unt) AS ad_unt`
  - `new_ad_unt` = `BITMAP_UNION(t2.new_ad_unt) AS new_ad_unt`
  - `refund_unt` = `BITMAP_UNION(t10.refund_unt) AS refund_unt`
  - `new_refund_unt` = `BITMAP_UNION(t10.new_refund_unt) AS new_refund_unt`

**全部来源表**：dim.dim_user_account_view | dim.dim_white_device_view | dwd.dwd_ad_bs_ad_match_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dim.dim_admob_amt_fix_rate_info | dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_user_wide_event_all_1d | tmp_active_user | dwm.dwm_ad_click_ad_lp_1h | dwm.dwm_ad_advert_place_cost_1d | tmp_bs_day_report_v3_t1 | tmp_bs_day_report_v3_t2 | tmp_bs_day_report_v3_t3 | tmp_bs_day_report_v3_t4 | tmp_bs_day_report_v3_t5 | tmp_bs_day_report_v3_t6 | tmp_bs_day_report_v3_t9 | tmp_bs_day_report_v3_t10 | dau_bitmap