# dwm.dwm_watch_user_playback_progress_track_1d_mid_mod1

## 业务说明

**定义**：统计每日用户短剧播放进度追踪的中间汇总数据（分片1）。

**使用场景**：供下游数仓模型使用，用于计算用户播放完成度、追剧进度等指标，支撑内容运营。


### 过滤条件含义

- `a.event_name IN ('playback_progress_track') AND PMOD(user_id, 3) = 1` → 筛选播放进度事件，并按用户ID取模分片1
- `CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 AND CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.watch_progress_percent') AS TEXT) < 101` → 过滤无剧集ID及播放进度异常的数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供底层所有App行为事件的明细数据
- `playback_progress_track` — 提取并过滤出有效的播放进度事件明细

---

文件：dwm/dwm_watch_user_playback_progress_track_1d_mid_mod1.sql
层级：dwm

## CTE 血缘

### CTE: playback_progress_track

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('playback_progress_track') AND PMOD(user_id, 3) = 1

## 最终 SELECT 血缘

  [MAIN] `playback_progress_track`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 AND CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.watch_progress_percent') AS TEXT) < 101 /* 过滤掉没有剧code的数据------------- */

**全部来源表**：dwd.dwd_flow_app_event_all_view | playback_progress_track