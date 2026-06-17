# ads.ads_bi_short_play_pop_rank_1d

## 业务说明

**定义**：统计短剧每日播放、解锁及变现数据，用于生成短剧热度排行榜。

**使用场景**：内容与运营团队使用。用于评估短剧热度及变现能力，辅助制定内容采购、推广资源倾斜及广告投放策略。


### 指标含义

- `watch_cnt` — 当日短剧总观看次数
- `eff_watch_cnt` — 当日短剧有效观看次数
- `watch_unt` — 短剧历史累计观看用户数
- `show_cnt` — 当日短剧内广告展示总次数
- `cost_amt` — 当日短剧广告投放消耗总金额
- `unlock_cnt` — 当日短剧剧集解锁总次数（含免费与广告）


### 过滤条件含义

- `WHERE a.dt BETWEEN DATE_SUB('${date_var}', 3) AND '${date_var}'` → 限定近3天数据，用于计算播放增长趋势
- `WHERE a.dt = '${date_var}' AND event_name IN ('episode_unlock_success', 'episode_unlock_ad_success', 'episode_unlock_free_success')` → 筛选各类剧集解锁成功事件


### 来源表作用

- `dwm.dwm_watch_user_play_time_real_1d` — 提供短剧每日播放次数与有效观看数据
- `dim.dim_short_play_id_info` — 提供短剧基础属性与维度信息
- `dws.dws_watch_short_play_td` — 提供短剧历史累计观看与完播用户数据
- `dwm.dwm_ad_user_ad_impressions_1d` — 提供短剧每日广告展示数据
- `dwm.dwm_ad_advert_place_cost_1d` — 提供短剧每日广告投放消耗与点击数据
- `dwd.dwd_flow_app_event_all_view` — 提供用户解锁剧集与点赞等行为明细数据

---

文件：ads/ads_bi_short_play_pop_rank_1d.sql
层级：ads

## CTE 血缘

### CTE: play_time_real

  [MAIN] `dwm.dwm_watch_user_play_time_real_1d`  别名 `a`
    用到字段：short_play_code, app_language, watch_cnt, dt, user_id, episode, lock_begin, eff_watch_cnt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：short_play_code, dt, user_id
    过滤条件：WHERE dt = '${date_var}'

### CTE: play_time_real_td

  [MAIN] `dws.dws_watch_short_play_td`  别名 `a`
    用到字段：short_play_code, app_language, watch_unt, end_episode_watch_unt, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: ad_impressions

  [MAIN] `dwm.dwm_ad_user_ad_impressions_1d`  别名 `a`
    用到字段：short_play_code, app_language, show_cnt, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: short_play_grow

  [MAIN] `dwm.dwm_watch_user_play_time_real_1d`  别名 `a`
    用到字段：short_play_code, app_language, dt, watch_cnt
    过滤条件：WHERE a.dt BETWEEN DATE_SUB('${date_var}', 3) AND '${date_var}'

### CTE: cost

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`  别名 `a`
    用到字段：short_play_code, app_language, cost_amt, click_cnt, impress_cnt, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: unlock

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：event_extra, app_language, dt, event_name, user_id
    过滤条件：WHERE a.dt = '${date_var}' AND event_name IN ('episode_unlock_success', 'episode_unlock_ad_success', 'episode_unlock_free_success')

### CTE: like_click

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：event_extra, app_language, dt, event_name, user_id
    过滤条件：WHERE a.dt = '${date_var}' AND event_name = 'like_click'

### CTE: pay

  [MAIN] `ads.ads_wide_user_order_subscrible_ad_1d`
    用到字段：short_play_code, app_language, all_income_fix_amt, ad_amt_fix, dt, user_id, is_order_user, is_subscription_user
    过滤条件：WHERE dt = '${date_var}'

### CTE: search

  [MAIN] `dwm.dwm_watch_user_enter_reel_play_1d`
    用到字段：short_play_code, app_language, enter_cnt, dt, page_from
    过滤条件：WHERE dt = '${date_var}' AND page_from IN ('search_result', 'all_search', 'search_recommend')

### CTE: temp1

  [MAIN] `play_time_real`  别名 `t1`
    用到字段：app_language, short_play_code, watch_cnt, eff_watch_unt, acc_unlock_unt

  [MAIN] `play_time_real_td`  别名 `t2`
    用到字段：app_language, short_play_code, finish_reel_play_total_unt, reel_play_total_unt

  [MAIN] `ad_impressions`  别名 `t3`
    用到字段：app_language, short_play_code, impressions_cnt

  [MAIN] `short_play_grow`  别名 `t4`
    用到字段：app_language, short_play_code, cur_watch_cnt, pre_watch_cnt

  [MAIN] `cost`  别名 `t5`
    用到字段：app_language, short_play_code, spend, clicks, impressions

  [MAIN] `unlock`  别名 `t6`
    用到字段：app_language, short_play_code, unlock_unt

  [MAIN] `like_click`  别名 `t7`
    用到字段：app_language, short_play_code, like_click_unt

  [MAIN] `pay`  别名 `t8`
    用到字段：app_language, short_play_code, pay_unt, all_income_fix_amt, ad_amt_fix

  [MAIN] `search`  别名 `t9`
    用到字段：app_language, short_play_code, search_score

### CTE: temp2

  [MAIN] `temp1`
    用到字段：app_language, watch_cnt, finish_watch_rate, pay_rate, avg_pay_amt, ad_k_amt, watch_grow_rate, ctr, lock_rate, like_rate

### CTE: temp3

  [MAIN] `temp1`
    用到字段：*, app_language, watch_cnt, finish_watch_rate, pay_rate, avg_pay_amt, ad_k_amt, watch_grow_rate, ctr, lock_rate, like_rate

  [MAIN] `temp2`
    用到字段：watch_q1_cnt, watch_q2_cnt, watch_q3_cnt, watch_q4_cnt, finish_watch_q1_rate, finish_watch_q2_rate, finish_watch_q3_rate, finish_watch_q4_rate, pay_q1_rate, pay_q2_rate, pay_q3_rate, pay_q4_rate, avg_pay_q1_amt, avg_pay_q2_amt, avg_pay_q3_amt, avg_pay_q4_amt, ad_k_q1_amt, ad_k_q2_amt, ad_k_q3_amt, ad_k_q4_amt, watch_grow_q1_rate, watch_grow_q2_rate, watch_grow_q3_rate, watch_grow_q4_rate, ctr_q1_rate, ctr_q2_rate, ctr_q3_rate, ctr_q4_rate, lock_q1_rate, lock_q2_rate, lock_q3_rate, lock_q4_rate, like_q1_rate, like_q2_rate, like_q3_rate, like_q4_rate, app_language, watch_cnt, finish_watch_rate, pay_rate, avg_pay_amt, ad_k_amt, watch_grow_rate, ctr, lock_rate, like_rate

## 最终 SELECT 血缘

  [MAIN] `temp3`

**全部来源表**：dwm.dwm_watch_user_play_time_real_1d | dim.dim_short_play_id_info | dws.dws_watch_short_play_td | dwm.dwm_ad_user_ad_impressions_1d | dwm.dwm_ad_advert_place_cost_1d | dwd.dwd_flow_app_event_all_view | ads.ads_wide_user_order_subscrible_ad_1d | dwm.dwm_watch_user_enter_reel_play_1d | play_time_real | play_time_real_td | ad_impressions | short_play_grow | cost | unlock | like_click | pay | search | temp1 | temp2 | temp3