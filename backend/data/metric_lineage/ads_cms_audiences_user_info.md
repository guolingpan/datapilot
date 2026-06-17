# ads.ads_cms_audiences_user_info

## 业务说明

**定义**：统计CMS受众用户的多维行为特征（播放、广告、解锁、充值等），用于精准营销。

**使用场景**：运营和营销团队使用，用于圈选特定行为特征的用户群体，进行定向推送、发券或广告投放策略调整。


### 指标含义

- `show_cnt` — 当日激励广告曝光总次数
- `unlock_cnt` — 当日成功解锁剧集的总次数
- `recharge_show_cnt` — 当日充值面板的展示总次数
- `order_create_cancel_cnt` — 当日解锁框创建订单后取消的总次数
- `ad_today_times` — 当日观看激励广告的总次数


### 过滤条件含义

- `is_add = 1 AND gold_type = 2` → 筛选获取特定奖励金币的记录
- `type = 'rewards'` → 仅统计激励广告类型的曝光
- `event_name IN ('unlockbox_order_create_cancel')` → 筛选解锁框订单取消事件


### 来源表作用

- `dim.dim_user_account_view` — 提供基础用户账户维度信息
- `dwd.dwd_grant_bs_bonus_record_view` — 提供用户获取奖励金币明细
- `dwm.dwm_watch_user_reel_play_1d` — 提供用户短剧播放汇总数据
- `dwm.dwm_ad_user_ad_impressions_1d` — 提供用户广告曝光汇总数据
- `dwm.dwm_csum_user_episode_unlock_success_1d` — 提供用户剧集解锁汇总数据
- `dwm.dwm_trade_user_recharge_show_1d` — 提供用户充值面板曝光汇总数据
- `dwm.dwm_trade_wide_order_create_info_1d` — 提供用户订单取消汇总数据
- `dwd.dwd_flow_app_event_all_view` — 提供用户行为事件明细
- `dwd.dwd_ad_incentive_ad_view` — 提供激励广告明细数据

---

文件：ads/ads_cms_audiences_user_info.sql
层级：ads

## CTE 血缘

### CTE: continue_t1

  [MAIN] `dwd.dwd_grant_bs_bonus_record_view`
    用到字段：user_id, create_time, gold_type, is_add
    过滤条件：WHERE create_time >= DATE_SUB('${date_var}', '30', DAY) AND create_time < DATE_ADD('${date_var}', '1', 'DAY') AND is_add = 1 AND gold_type = 2

### CTE: reel_play

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`
    用到字段：dt, user_id
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}'

### CTE: ad_impressions

  [MAIN] `dwm.dwm_ad_user_ad_impressions_1d`
    用到字段：user_id, show_cnt, dt, type
    过滤条件：WHERE dt = '${date_var}' AND type = 'rewards'

### CTE: episode_unlock_success

  [MAIN] `dwm.dwm_csum_user_episode_unlock_success_1d`
    用到字段：user_id, unlock_cnt, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: recharege_show

  [MAIN] `dwm.dwm_trade_user_recharge_show_1d`
    用到字段：user_id, recharge_show_cnt, dt, scene
    过滤条件：WHERE dt = '${date_var}'

### CTE: order_cancel

  [MAIN] `dwm.dwm_trade_wide_order_create_info_1d`
    用到字段：user_id, order_create_cancel_cnt, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, user_id, event_id, event_name, server_time
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('unlockbox_order_create_cancel') AND NOT user_id IS NULL

### CTE: incentive

  [MAIN] `dwd.dwd_ad_incentive_ad_view`
    用到字段：user_id, ad_today_times, dt
    过滤条件：WHERE dt = DATE_SUB('${date_var}', '1', DAY)

### CTE: watch

  [MAIN] `dwd.dwd_watch_user_watch_history_view`
    用到字段：user_id, drama_id, last_watch_time, short_play_id, dt, id, watched_max_episode_num

### CTE: inapp

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：user_id, dollar, short_play_id, order_status, dt
    过滤条件：WHERE order_status IN (2, 5)

### CTE: sub

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：user_id, status, start_time, end_time, create_time, real_dollar, short_play_id, product_id, id
    过滤条件：WHERE status IN (1, 2, 5)

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b`
    用到字段：real_dollar, short_play_id, duration, user_id, product_id, status, end_time, id
    过滤条件：WHERE status IN (1, 2, 5)

### CTE: short_play_class

  [MAIN] `dim.dim_mg_short_play_class_view`  别名 `a`
    用到字段：short_play_id, class_id

  [MAIN] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：short_play_code, short_play_id

## 最终 SELECT 血缘

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：user_id, create_time, bonus, coins

  [LEFT] `continue_t1`  别名 `ct1`
    用到字段：max_continue_day30, user_id, type
    JOIN ON：acc.user_id = ct1.user_id AND ct1.type = 1

  [LEFT] `continue_t1`  别名 `ct2`
    用到字段：max_continue_day30, max_continue_day7, user_id, type
    JOIN ON：acc.user_id = ct2.user_id AND ct2.type = 2

  [LEFT] `continue_t1`  别名 `ct3`
    用到字段：max_continue_day30, max_continue_day7, user_id, type
    JOIN ON：acc.user_id = ct3.user_id AND ct3.type = 3

  [LEFT] `ad_impressions`
    用到字段：user_id, show_cnt
    JOIN ON：acc.user_id = ad_impressions.user_id

  [LEFT] `episode_unlock_success`
    用到字段：unlock_cnt, user_id
    JOIN ON：acc.user_id = episode_unlock_success.user_id

  [LEFT] `recharege_show`
    用到字段：recharge_show_cnt, unlock_pop_cnt, user_id
    JOIN ON：acc.user_id = recharege_show.user_id

  [LEFT] `order_cancel`
    用到字段：order_cancel_cnt, unlockbox_order_cancel_cnt, user_id
    JOIN ON：acc.user_id = order_cancel.user_id

  [LEFT] `incentive`
    用到字段：incentive_ad_cnt_yesterday, ad3_day_times, ad7_day_times, ad30_day_times, ad_total_times, user_id
    JOIN ON：acc.user_id = incentive.user_id

  [LEFT] `watch`
    用到字段：watch_short_play_ids, watch_sp_epis, lst_watch_short_play_id, watch_sps, eff_watch_sps, watch_total_epis_nums, user_id
    JOIN ON：acc.user_id = watch.user_id

  [LEFT] `reel_play`
    用到字段：max_continue_day30, user_id
    JOIN ON：acc.user_id = reel_play.user_id

  [LEFT] `inapp`
    用到字段：inapp_cnt_td, inapp_cnt, inapp_cnt7, inapp_cnt30, inapp_amt_td, inapp_amt, inapp_amt7, user_id, inapp_short_play_id_td
    JOIN ON：acc.user_id = inapp.user_id

  [LEFT] `sub`
    用到字段：sub_type_30, sub_end_time, week_sub_end_time, month_sub_end_time, sub_status, lst_sub_type, sub_cnt_td, sub_cnt30, sub_amt_td, user_id, sub_short_play_id_td
    JOIN ON：acc.user_id = sub.user_id

  [LEFT] `dws.dws_user_wide_active_td`  别名 `active`
    用到字段：country_code, app_language, platform, model, app_version, os_version, lst_active_tm, user_id, dt
    JOIN ON：acc.user_id = active.user_id AND active.dt = '${date_var}'

  [LEFT] `dim.dim_bs_country_timezone_view`  别名 `cc`
    用到字段：time_zone, abbr_name
    JOIN ON：active.country_code = cc.abbr_name

  [LEFT] `dws.dws_ad_user_admatch_td`  别名 `adm`
    用到字段：channel, campaign_name, short_play_code, user_id, dt
    JOIN ON：acc.user_id = adm.user_id AND adm.dt = '${date_var}'

  [LEFT] `dim.dim_bs_user_config_view`  别名 `cf`
    用到字段：renew_status, user_id
    JOIN ON：acc.user_id = cf.user_id

  [LEFT] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：label_id, short_play_id, sub_class_id, short_play_code
    JOIN ON：adm.short_play_code = sp.short_play_code

  [LEFT] `short_play_class`  别名 `sp_class`
    用到字段：sub_class_ids, short_play_code
    JOIN ON：adm.short_play_code = sp_class.short_play_code

**全部来源表**：dwd.dwd_grant_bs_bonus_record_view | dwm.dwm_watch_user_reel_play_1d | dwm.dwm_ad_user_ad_impressions_1d | dwm.dwm_csum_user_episode_unlock_success_1d | dwm.dwm_trade_user_recharge_show_1d | dwm.dwm_trade_wide_order_create_info_1d | dwd.dwd_flow_app_event_all_view | dwd.dwd_ad_incentive_ad_view | dwd.dwd_watch_user_watch_history_view | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dim.dim_sub_product_info_view | dim.dim_mg_short_play_class_view | dim.dim_short_play_id_info | dim.dim_user_account_view | continue_t1 | ad_impressions | episode_unlock_success | recharege_show | order_cancel | incentive | watch | reel_play | inapp | sub | dws.dws_user_wide_active_td | dim.dim_bs_country_timezone_view | dws.dws_ad_user_admatch_td | dim.dim_bs_user_config_view | short_play_class