# ads.ads_feed_drama_rate

## 业务说明

**定义**：统计短剧在信息流场景下的播放、有效播放及完播情况，用于评估分发效果。

**使用场景**：短剧运营和推荐算法团队使用。用于评估短剧在信息流中的吸睛程度与内容质量，优化推荐分发策略。


### 指标含义

- `cns_feed_immersion` — 信息流沉浸式播放量，即从短剧频道进入沉浸场景的播放数
- `cn_reel_play` — 短剧总播放量，统计单集的整体播放次数
- `cns_feed_effect` — 信息流有效播放量，通常指播放进度超过30%的次数
- `cn_complete_play` — 短剧完播量，统计单集完整播放结束的次数


### 过滤条件含义

- `page_from = 'shorts' AND scene = 'immersion'` → 限定短剧频道且为沉浸式播放场景


### 来源表作用

- `ads.ads_episode_play_info_td` — 提供短剧单集基础播放明细
- `dwm.dwm_watch_user_reel_play_1d` — 提供短剧沉浸式播放汇总数据
- `dws.dws_watch_epis_playback_progress_track_td` — 提供短剧单集完播进度数据
- `dws.dws_watch_epis_playback_progress_track_1d` — 提供短剧有效播放(30%进度)数据
- `dim.dim_short_play_drama_info_view` — 关联短剧与剧集的基础维度信息

---

文件：ads/ads_feed_drama_rate.sql
层级：ads

## CTE 血缘

### CTE: reel_play

  [MAIN] `ads.ads_episode_play_info_td`
    用到字段：reel_id, episode, play_user, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`
    用到字段：short_play_code, episode, watch_cnt, scene, page_from, dt
    过滤条件：WHERE dt > DATE_SUB('${date_var}', '7', DAY) AND dt <= '${date_var}' AND page_from = 'shorts' AND scene = 'immersion' /* 播放页面 --- */

### CTE: playback

  [MAIN] `dws.dws_watch_epis_playback_progress_track_td`
    用到字段：short_play_code, episode, dt, comp_unt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dws.dws_watch_epis_playback_progress_track_1d`
    用到字段：short_play_code, episode, watch_30percent_cnt, dt
    过滤条件：WHERE dt > DATE_SUB('${date_var}', '7', DAY) AND dt <= '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `reel_play`
    用到字段：episode, cns_feed_immersion, cn_reel_play, short_play_code

  [INNER] `playback`
    用到字段：cns_feed_effect, cn_complete_play, short_play_code, episode
    JOIN ON：reel_play.short_play_code = playback.short_play_code AND reel_play.episode = playback.episode

  [INNER] `dim.dim_short_play_drama_info_view`  别名 `c`
    用到字段：short_play_id, drama_id, short_play_code, episode
    JOIN ON：reel_play.short_play_code = c.short_play_code AND reel_play.episode = c.episode

**全部来源表**：ads.ads_episode_play_info_td | dwm.dwm_watch_user_reel_play_1d | dws.dws_watch_epis_playback_progress_track_td | dws.dws_watch_epis_playback_progress_track_1d | reel_play | playback | dim.dim_short_play_drama_info_view