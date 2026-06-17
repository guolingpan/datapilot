# ads.ads_bi_activity_point_rank_1d

## 业务说明

**定义**：每日活动积分排行榜报表，用于统计用户在营销活动中的各项任务积分及排名。

**使用场景**：活动运营人员使用，用于监控活动参与度、任务完成情况以及作为排行榜发奖的依据。


### 指标含义

- `sign_cnt` — 用户参与签到任务的总次数
- `click_fav_cnt` — 用户点击收藏任务的总次数
- `newbie_task_cnt` — 用户完成新手任务的总次数
- `daily_task_cnt` — 用户完成日常任务的总次数
- `watch_episode_cnt` — 用户观看短剧的总集数
- `watch_drama_cnt` — 用户观看短剧的总部数
- `is_vip_renew` — 用户参与VIP续费的次数或状态
- `vip_pay_amount` — 用户购买VIP的实际支付总金额
- `is_iap_buy` — 用户参与应用内购买的次数或状态
- `iap_9` — 用户特定应用内购买行为的统计值
- `points_value` — 用户在活动中获得的积分总值
- `real_dollar` — 用户在活动期间的实际消费总金额


### 过滤条件含义

- `WHERE update_time >= activity_start_time AND update_time <= activity_end_time` → 仅统计活动有效期内产生的积分记录


### 来源表作用

- `dwd.dwd_bs_marketing_points_record_view` — 提供用户积分获取明细及各项任务行为数据
- `dwd.dwd_bs_marketing_points_ranking_view` — 提供用户在排行榜的展示状态(是否上榜/展示)

---

文件：ads/ads_bi_activity_point_rank_1d.sql
层级：ads

## CTE 血缘

### CTE: points_base

  [MAIN] `dwd.dwd_bs_marketing_points_record_view`
    用到字段：update_time, activity_id, user_id, nick_name, leaderboard_id, point_type, sub_point_type, point_variable, points_value, act_ml_link_title, act_ml_page_title, user_country_code, user_platform, sub_real_dollar, lb_points_start_time, lb_points_end_time, lb_business_type, user_type
    过滤条件：WHERE CAST(update_time AS DATE) = '${date_var}'

### CTE: points_valid

  [MAIN] `points_base`
    用到字段：update_time, activity_start_time, activity_end_time
    过滤条件：WHERE update_time >= activity_start_time AND update_time <= activity_end_time

### CTE: points_agg

  [MAIN] `points_valid`
    用到字段：user_id, nick_name, country_code, platform, user_type_name, activity_id, link_title, page_title, leaderboard_id, business_type_name, activity_start_time, activity_end_time, real_dollar, points_value, sub_point_type, point_variable, point_type

### CTE: show_flag

  [MAIN] `dwd.dwd_bs_marketing_points_ranking_view`
    用到字段：user_id, leaderboard_id, is_show

### CTE: ranked_result

  [MAIN] `points_agg`  别名 `a`
    用到字段：user_id, nick_name, country_code, platform, user_type_name, activity_id, link_title, page_title, leaderboard_id, business_type_name, activity_start_time, activity_end_time, sign_cnt, click_fav_cnt, newbie_task_cnt, daily_task_cnt, watch_episode_cnt, watch_drama_cnt, is_vip_renew, vip_pay_amount, is_iap_buy, iap_9_99_cnt, iap_49_99_cnt, iap_99_99_cnt, sign_points, click_fav_points, newbie_task_points, daily_task_points, watch_episode_points, watch_drama_points, vip_open_points, vip_pay_points, iap_buy_points, iap_9_99_points, iap_49_99_points, iap_99_99_points, total_points

  [MAIN] `show_flag`  别名 `s`
    用到字段：is_show_user, user_id, leaderboard_id

## 最终 SELECT 血缘

  [MAIN] `ranked_result`

**全部来源表**：dwd.dwd_bs_marketing_points_record_view | points_base | points_valid | dwd.dwd_bs_marketing_points_ranking_view | points_agg | show_flag | ranked_result