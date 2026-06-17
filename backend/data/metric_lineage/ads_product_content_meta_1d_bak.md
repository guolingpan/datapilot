# ads.ads_product_content_meta_1d_bak

## 业务说明

**定义**：统计每日短剧的播放、点赞、解锁及消耗等核心内容表现指标。

**使用场景**：供内容运营和投放团队使用，评估短剧质量、用户留存及投放ROI，指导短剧采买与推广策略。


### 指标含义

- `cost_amt` — 每日广告投放消耗总金额
- `watch_unt` — 观看该短剧的去重用户总数
- `end_episode_watch_unt` — 观看至最后一集的去重用户数
- `eff_watch_cnt` — 满足有效播放时长标准的观看次数


### 过滤条件含义

- `WHERE NOT COALESCE(b.short_play_code, c.short_play_code, d.short_play_code, e.short_play_code) IS NULL` → 剔除无任何播放或消耗行为的短剧
- `WHERE dt = '${date_var}' AND event_name = 'like_click'` → 仅统计用户的点赞行为事件


### 来源表作用

- `dim.dim_short_play_id_info` — 提供短剧名称、集数等基础属性
- `dwm.dwm_ad_advert_place_cost_1d` — 提供短剧每日广告投放消耗金额
- `dwd.dwd_flow_app_event_all_view` — 提供短剧的用户点赞行为明细
- `dwm.dwm_watch_user_play_time_real_1d` — 提供短剧用户播放时长与有效观看
- `dws.dws_watch_short_play_td` — 提供短剧累计观看与完播人数
- `dwm.dwm_csum_user_episode_unlock_ad_success_1d` — 提供用户看广告解锁剧集的数据
- `dwm.dwm_csum_user_episode_unlock_success_1d` — 提供用户解锁剧集成功的整体数据

---

文件：ads/ads_product_content_meta_1d_bak.sql
层级：ads

## CTE 血缘

### CTE: short_play

  [MAIN] `dim.dim_short_play_id_info`  别名 `a`
    用到字段：short_play_id, short_play_code, total_episodes, origin_release_time, short_play_name, short_play_name_alias, short_play_type, short_play_business, short_play_screenwriter, short_play_chief_editor_of, short_play_chief_editor_of_z, short_play_content_team, language_code, language_name, cost_amt, dt, user_id, event_extra, country_code, event_name, watch_unt, end_episode_watch_unt, episode, eff_watch_cnt, episode_cnt
    过滤条件：WHERE NOT COALESCE(b.short_play_code, c.short_play_code, d.short_play_code, e.short_play_code) IS NULL

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`
    用到字段：short_play_code, cost_amt, dt, country_code
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：event_extra, user_id, country_code, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'like_click'

  [MAIN] `dwm.dwm_watch_user_play_time_real_1d`  别名 `a`
    用到字段：short_play_code, dt, country_code, user_id, episode, eff_watch_cnt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dws.dws_watch_short_play_td`
    用到字段：short_play_code, watch_unt, end_episode_watch_unt, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_csum_user_episode_unlock_ad_success_1d`
    用到字段：short_play_code, user_id, country_code, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_csum_user_episode_unlock_success_1d`
    用到字段：short_play_code, user_id, country_code, dt
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `short_play`  别名 `a`
    用到字段：total_episodes, origin_release_time, short_play_name, short_play_name_alias, short_play_type, short_play_business, short_play_screenwriter, short_play_chief_editor_of, short_play_chief_editor_of_z, short_play_content_team, finish_watch_15_unt, country_code, finish_watch_unt, language_code, language_name, short_play_code, spend, watch_unt, unlock_unt, like_unt, fst_eff_watch_unt, fst_watch_unt, short_play_id, user_id, episode
    过滤条件：WHERE dt BETWEEN DATE_SUB('${date_var}', 1) AND '${date_var}'

  [LEFT] 内联子查询 `b`
    来源表：ads.ads_product_content_meta_1d_bak
    过滤条件：dt <= DATE_SUB('${date_var}', 1) AND dt >= '${date_var}' QUALIFY ROW_NUMBER() OVER (PARTITION BY short_play_code

  [LEFT] 内联子查询 ```
    来源表：ads.

**分组维度**：1

**全部来源表**：dim.dim_short_play_id_info | dwm.dwm_ad_advert_place_cost_1d | dwd.dwd_flow_app_event_all_view | dwm.dwm_watch_user_play_time_real_1d | dws.dws_watch_short_play_td | dwm.dwm_csum_user_episode_unlock_ad_success_1d | dwm.dwm_csum_user_episode_unlock_success_1d | short_play