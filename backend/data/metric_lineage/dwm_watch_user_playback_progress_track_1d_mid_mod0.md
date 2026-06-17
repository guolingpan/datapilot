# dwm.dwm_watch_user_playback_progress_track_1d_mid_mod0

## 业务说明

**定义**：统计用户每日剧集播放进度事件的中间表（分片0），用于后续观看行为分析。

**使用场景**：数据开发和分析师使用。用于清洗和提取合法的用户播放进度事件，作为下游计算完播率等指标的中间层。


### 过滤条件含义

- `a.event_name IN ('playback_progress_track')` → 仅筛选“播放进度跟踪”事件
- `PMOD(user_id, 3) = 0` → 按用户ID取模，提取分片0的数据
- `CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0` → 过滤掉没有关联剧集ID的无效数据
- `CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.watch_progress_percent') AS TEXT) < 101` → 剔除观看进度异常（大于100%）的数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端所有用户行为事件的底层明细
- `playback_progress_track` — 提取并初步过滤出的播放进度事件临时数据集

---

文件：dwm/dwm_watch_user_playback_progress_track_1d_mid_mod0.sql
层级：dwm

## CTE 血缘

### CTE: playback_progress_track

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('playback_progress_track') AND PMOD(user_id, 3) = 0

## 最终 SELECT 血缘

  [MAIN] `playback_progress_track`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 AND CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.watch_progress_percent') AS TEXT) < 101 /* 过滤掉没有剧code的数据------------- */

**全部来源表**：dwd.dwd_flow_app_event_all_view | playback_progress_track