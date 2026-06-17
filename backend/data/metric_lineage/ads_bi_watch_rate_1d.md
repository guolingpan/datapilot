# ads.ads_bi_watch_rate_1d

## 业务说明

**定义**：统计每日短剧用户的曝光、进入、播放等转化漏斗指标。

**使用场景**：运营和产品团队用于监控短剧播放漏斗转化率，评估剧集吸引力，优化内容分发与推荐策略。


### 指标含义

- `jump` — 解析并跳转的总次数
- `install` — 成功拉取剧集资源的总次数
- `enter_cnt` — 进入短剧播放页的去重用户数
- `reel_play_cnt` — 发生短剧播放行为的去重用户数
- `active_cnt` — 发生互动或启动APP的活跃用户数
- `enter_scene_cnt` — 进入特定剧集场景的去重用户数
- `eff_watch_cnt` — 产生有效播放时长的去重用户数
- `show_cnt` — 短剧展现给用户的曝光总次数
- `play_cnt` — 短剧被用户播放的总次数
- `short_cnt` — 用户播放的短剧部数总和


### 过滤条件含义

- `event_name IN ('parse_to_jump', 'start_to_parse')` → 筛选解析与跳转相关行为事件
- `event_name IN ('interactive', 'app_start', 'app_launch')` → 筛选互动与APP启动等活跃事件
- `eff_watch_cnt > 0` → 筛选产生实际有效播放的数据


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供基础用户画像与设备属性
- `dwd.dwd_flow_app_event_all_view` — 提供用户行为事件明细
- `dwm.dwm_watch_user_enter_reel_play_1d` — 提供用户进入剧集页汇总数据
- `dwm.dwm_watch_user_reel_play_1d` — 提供用户实际播放剧集汇总数据
- `dwm.dwm_user_wide_active_1d` — 提供用户每日活跃状态数据
- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户有效播放时长与次数

---

文件：ads/ads_bi_watch_rate_1d.sql
层级：ads

## CTE 血缘

### CTE: user

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, country_code, platform, os_version, app_language, app_version, campaign_id, campaign_name, short_play_code, short_play_name, channel, invest, optimizer, optimizer_group_id, optimizer_group_name, user_id, match_id, reg_tm
    过滤条件：WHERE dt <= '${date_var}'

### CTE: request

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, dt, event_name, event_extra
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('parse_to_jump', 'start_to_parse')

### CTE: enter_reel_play

  [MAIN] `dwm.dwm_watch_user_enter_reel_play_1d`
    用到字段：user_id, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: reel_play

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`
    用到字段：user_id, dt, short_play_code, watch_cnt, scene, episode, page_from
    过滤条件：WHERE dt = '${date_var}'

### CTE: active

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：user_id, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('interactive', 'app_start', 'app_launch')

### CTE: playtime

  [MAIN] `dwm.dwm_watch_user_play_time_real_1d`
    用到字段：user_id, eff_watch_cnt, dt, short_play_code, episode, scene
    过滤条件：WHERE dt = '${date_var}' AND eff_watch_cnt > 0

### CTE: reelshow

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dt, event_name, event_extra

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, dt, event_name, event_extra
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'reel_show'

### CTE: playtimereal

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, event_extra, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('play_time_real') AND GET_JSON_OBJECT(event_extra, '$.seconds') > 0 AND GET_JSON_OBJECT(event_extra, '$.seconds') < 300

## 最终 SELECT 血缘

  [MAIN] `user`  别名 `a`
    用到字段：dt, country_code, platform, os_version, app_language, app_version, channel, user_type, short_play_code, campaign_id, optimizer_group_name, optimizer, invest, campaign_name, user_id, *, short_play_name, optimizer_group_id, reg_days

  [LEFT] `request`  别名 `b`
    用到字段：jump, install, user_id
    JOIN ON：a.user_id = b.user_id

  [LEFT] `enter_reel_play`  别名 `c`
    用到字段：user_id
    JOIN ON：a.user_id = c.user_id

  [LEFT] `reel_play`  别名 `d`
    用到字段：play_cnt, short_cnt, feed_enter_cnt, user_id, feed_user_cnt, feed_from_user_cnt
    JOIN ON：a.user_id = d.user_id

  [LEFT] `active`  别名 `e`
    用到字段：user_id
    JOIN ON：a.user_id = e.user_id

  [LEFT] `playtime`  别名 `f`
    用到字段：play_time_cnt, feed_real_cnt, user_id
    JOIN ON：a.user_id = f.user_id

  [LEFT] `reelshow`  别名 `g`
    用到字段：show_cnt, user_id
    JOIN ON：a.user_id = g.user_id

  [LEFT] `playtimereal`  别名 `h`
    用到字段：play_real_seconds, user_id
    JOIN ON：a.user_id = h.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14

**输出指标（聚合）**：
  - `jump` = `SUM(b.jump) AS jump`
  - `install` = `SUM(b.install) AS install /* 拉剧率 */`
  - `enter_cnt` = `COUNT(DISTINCT c.user_id) AS enter_cnt /* 进入剧人数 */`
  - `reel_play_cnt` = `COUNT(DISTINCT d.user_id) AS reel_play_cnt`
  - `active_cnt` = `COUNT(DISTINCT e.user_id) AS active_cnt /* 剧集播放率 */`
  - `enter_scene_cnt` = `COUNT(DISTINCT c.user_id) AS enter_scene_cnt /* 剧集进入率 */`
  - `eff_watch_cnt` = `COUNT(DISTINCT f.user_id) AS eff_watch_cnt /* 有效播放人数 */`
  - `show_cnt` = `SUM(g.show_cnt) AS show_cnt /* 人均剧曝光次数 */`
  - `play_cnt` = `SUM(d.play_cnt) AS play_cnt /* 人均进入剧集数 */`
  - `short_cnt` = `SUM(d.short_cnt) AS short_cnt /* 人均播放剧数 */`
  - `play_time_cnt` = `SUM(f.play_time_cnt) AS play_time_cnt /* 人均有效播放集数 */`
  - `play_real_seconds` = `SUM(h.play_real_seconds) AS play_real_seconds /* 人均播放时长 */`
  - `feed_user_cnt` = `SUM(CASE WHEN d.feed_user_cnt > 0 THEN 1 ELSE 0 END) AS feed_user_cnt /* Feed流浏览人数 */`
  - `feed_from_user_cnt` = `SUM(CASE WHEN d.feed_from_user_cnt > 0 THEN 1 ELSE 0 END) AS feed_from_user_cnt /* Feed流沉浸页进入人数 */`
  - `feed_real_cnt` = `SUM(f.feed_real_cnt) AS feed_real_cnt /* Feed流有效播放次数 */`
  - `feed_enter_cnt` = `SUM(d.feed_enter_cnt) AS feed_enter_cnt /* Feed流进入次数 */`

**全部来源表**：ads.ads_wide_user_create_v3_1d | dwd.dwd_flow_app_event_all_view | dwm.dwm_watch_user_enter_reel_play_1d | dwm.dwm_watch_user_reel_play_1d | dwm.dwm_user_wide_active_1d | dwm.dwm_watch_user_play_time_real_1d | dim.dim_user_account_view | user | request | enter_reel_play | reel_play | active | playtime | reelshow | playtimereal