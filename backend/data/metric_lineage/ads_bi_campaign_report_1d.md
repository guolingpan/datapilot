# ads.ads_bi_campaign_report_1d

## 业务说明

**定义**：统计每日广告计划维度的活跃、播放及变现数据，用于投放效果评估。

**使用场景**：市场投放与运营人员使用，用于评估各广告计划的拉新质量、ROI及用户留存，从而优化投放策略和预算分配。


### 指标含义

- `order_amt` — 总订单金额，统计该广告计划带来的总收入
- `subscription_amt` — 总订阅金额，统计该广告计划带来的订阅收入
- `ad_amt` — 广告变现收入，统计该计划带来的广告收益
- `new_user_order_amt` — 新用户订单金额，用于评估拉新用户的付费能力
- `watch_times` — 观看次数或时长，统计用户观看短剧的活跃度


### 过滤条件含义

- `user_id IN (SELECT DISTINCT user_id FROM dwm.dwm_user_wide_active_1d WHERE dt = '${date_var}')` → 仅统计当日活跃用户的短剧播放数据


### 来源表作用

- `ads.ads_wide_user_order_subscrible_ad_1d` — 提供订单、订阅及广告变现收入数据
- `dwm.dwm_user_wide_active_1d` — 提供用户活跃及注册天数等留存信息
- `dwm.dwm_watch_user_reel_play_1d` — 提供用户短剧播放行为数据
- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户实际观看短剧时长数据
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因与匹配基础信息
- `dim.dim_short_play_id_info` — 提供短剧基础属性维度信息

---

文件：ads/ads_bi_campaign_report_1d.sql
层级：ads

## CTE 血缘

### CTE: pay_info

  [MAIN] `ads.ads_wide_user_order_subscrible_ad_1d`  别名 `a`
    用到字段：country_code, app_language, app_version, platform, campaign_id, ad_match_id, order_amt, order_net_amt, subscription_amt, subscription_net_amt, ad_amt_fix, new_user_order_amt, new_user_order_net_amt, new_user_subscription_amt, new_user_subscription_net_amt, user_id, dt, new_user_ad_amt_fix, ad_amt, new_user_ad_amt, refund_subscription_amt, new_user_refund_subscription_amt
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dt
    过滤条件：WHERE a.dt = '${date_var}'

### CTE: active_user

  [MAIN] `dwm.dwm_user_wide_active_1d`  别名 `a`
    用到字段：country_code, app_language, app_version, platform, user_id, dt, reg_days, event_name
    过滤条件：WHERE dt = '${date_var}'

### CTE: reel_play

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`  别名 `a`
    用到字段：country_code, app_language, app_version, platform, user_id, reg_days, dt
    过滤条件：WHERE dt = '${date_var}' AND user_id IN (SELECT DISTINCT user_id FROM dwm.dwm_user_wide_active_1d WHERE dt = '${date_var}')

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：user_id, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: play_time_real

  [MAIN] `dwm.dwm_watch_user_play_time_real_1d`  别名 `a`
    用到字段：country_code, app_language, app_version, platform, watch_times, dt, reg_days, user_id, short_play_code, episode
    过滤条件：WHERE dt = '${date_var}'

### CTE: online_subscrible

  [MAIN] `dwm.dwm_trade_user_online_subscribe_1d`  别名 `a`
    用到字段：country_code, app_version, platform, campaign_id, ad_match_id, user_id, dt
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dt
    过滤条件：WHERE a.dt = '${date_var}'

### CTE: click_ad_lp

  [MAIN] `dwm.dwm_ad_click_ad_lp_1h`  别名 `t`
    用到字段：country_code, platform, campaign_id, pv_cnt, click_cnt, dt
    过滤条件：WHERE t.dt = '${date_var}'

### CTE: cost_info

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`
    用到字段：country_code, app_language, platform, campaign_id, cost_amt, cost_net_amt, click_cnt, gross_impress_cnt, impress_cnt, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: new_user

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：country_code, app_language, app_version, platform, campaign_id, dt, user_id, match_id
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`

  [LEFT] `dwd.dwd_ad_bs_ad_match_view`  别名 `adm`
    用到字段：campaign_name, adset_id, ad_id, short_play_code, cp_optimizer_group_id, cp_optimizer, cp_channel, cp_invest, id
    JOIN ON：t.ad_match_id = adm.id

  [LEFT] `dim.dim_short_play_id_info`  别名 `s`
    用到字段：short_play_name, short_play_name_alias, language_name, short_play_type, short_play_code
    JOIN ON：adm.short_play_code = s.short_play_code

**全部来源表**：ads.ads_wide_user_order_subscrible_ad_1d | dim.dim_user_account_view | dwm.dwm_user_wide_active_1d | dwm.dwm_watch_user_reel_play_1d | dwm.dwm_watch_user_play_time_real_1d | dwm.dwm_trade_user_online_subscribe_1d | dwm.dwm_ad_click_ad_lp_1h | dwm.dwm_ad_advert_place_cost_1d | ads.ads_wide_user_create_v3_1d | dwd.dwd_ad_bs_ad_match_view | dim.dim_short_play_id_info