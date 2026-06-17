# dwm.dwm_watch_user_playback_progress_track_1d_mid_mod2

## 业务说明

**定义**：统计用户每日短剧播放进度中间表（分片2），用于观剧行为分析。

**使用场景**：供内容运营和产品团队分析用户在短剧上的播放进度与流失节点，以优化内容质量与推荐策略。


### 过滤条件含义

- `a.event_name IN ('playback_progress_track') AND PMOD(user_id, 3) = 2` → 筛选播放进度事件且按用户ID分片处理
- `CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 AND CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.watch_progress_percent') AS TEXT) < 101` → 剔除无剧集ID及播放进度异常的数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供底层APP全量用户行为事件明细数据
- `playback_progress_track` — 提取并清洗出的有效播放进度事件中间结果

---

文件：dwm/dwm_watch_user_playback_progress_track_1d_mid_mod2.sql
层级：dwm

## CTE 血缘

### CTE: playback_progress_track

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('playback_progress_track') AND PMOD(user_id, 3) = 2

## 最终 SELECT 血缘

  [MAIN] `playback_progress_track`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 AND CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.watch_progress_percent') AS TEXT) < 101 /* 过滤掉没有剧code的数据------------- */

**全部来源表**：dwd.dwd_flow_app_event_all_view | playback_progress_track