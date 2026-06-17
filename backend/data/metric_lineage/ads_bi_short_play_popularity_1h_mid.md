# ads.ads_bi_short_play_popularity_1h_mid

## 业务说明

**定义**：统计每小时各短剧的广告消耗与播放热度，用于短剧投放效果监控。

**使用场景**：投放优化师和运营人员使用，用于实时监控短剧买量成本及播放热度，及时调整广告预算和投放策略。


### 指标含义

- `spend` — 广告总花费金额
- `clicks` — 广告总点击次数
- `impressions` — 广告总曝光次数


### 过滤条件含义

- `WHERE a.dt = TO_DATE(NOW()) AND is_valid_report_v3 = 1` → 仅保留V3版本的有效广告上报数据


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供底层广告归因与匹配明细
- `dwm.dwm_user_wide_active_1d` — 补充用户的平台、语言等画像维度
- `dwm.dwm_ad_advert_place_cost_1d` — 提供广告计划的消耗与展现数据
- `dwm.dwm_watch_user_reel_play_1d` — 提供短剧实际播放行为数据
- `dim.dim_short_play_id_info` — 提供短剧集数等基础属性信息

---

文件：ads/ads_bi_short_play_popularity_1h_mid.sql
层级：ads

## CTE 血缘

### CTE: match

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `a`
    用到字段：dt, campaign_id, platform, user_id, reg_days, app_language, country_code, is_valid_report_v3, lst_tm
    过滤条件：WHERE a.dt = TO_DATE(NOW()) AND is_valid_report_v3 = 1

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：user_id, reg_days, platform, app_language, country_code, dt, lst_tm
    过滤条件：WHERE dt = TO_DATE(NOW())

### CTE: match2

  [MAIN] `match`  别名 `a`
    用到字段：*, campaign_id, country_code, match_unt

### CTE: cost

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`  别名 `a`
    用到字段：dt, short_play_code, country_code, campaign_id, cost_amt, match_total_unt, click_cnt, impress_cnt, match_unt
    过滤条件：WHERE a.dt = TO_DATE(NOW())

  [MAIN] `match2`  别名 `b`
    用到字段：app_language, user_type, platform, campaign_id, country_code, cost_amt, match_total_unt, click_cnt, impress_cnt, match_unt
    过滤条件：WHERE a.dt = TO_DATE(NOW())

### CTE: reel_play_td

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`  别名 `a`
    用到字段：short_play_code, country_code, app_language, platform, user_id, dt, reg_days, episode
    过滤条件：WHERE a.dt <= TO_DATE(NOW())

  [MAIN] `dim.dim_short_play_id_info`  别名 `c`
    用到字段：short_play_code, episode, total_episodes
    过滤条件：WHERE a.dt <= TO_DATE(NOW())

### CTE: temp

  [MAIN] `cost`  别名 `t1`
    用到字段：hours, short_play_code, country_code, app_language, user_type, platform, spend, clicks, impressions

  [MAIN] `reel_play_td`  别名 `t2`
    用到字段：hours, short_play_code, country_code, app_language, user_type, platform, reel_play_total_unt, finish_reel_play_total_unt

## 最终 SELECT 血缘

  [MAIN] `temp`  别名 `a`
    用到字段：*, short_play_code, dt, campaign_id, platform, country_code, app_language, user_id, reg_days

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dwm.dwm_user_wide_active_1d | match | dwm.dwm_ad_advert_place_cost_1d | match2 | dwm.dwm_watch_user_reel_play_1d | dim.dim_short_play_id_info | cost | reel_play_td | temp