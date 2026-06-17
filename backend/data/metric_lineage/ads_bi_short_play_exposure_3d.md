# ads.ads_bi_short_play_exposure_3d

## 业务说明

**定义**：统计近3天各短剧的曝光情况及大盘活跃数据，用于短剧曝光效果分析。

**使用场景**：运营和内容团队使用，用于评估短剧近3天的曝光转化效果，辅助排播和流量分发决策。


### 指标含义

- `exposure_pv_3d` — 近3天短剧曝光总次数
- `exposure_uv_3d` — 近3天观看短剧曝光的去重用户数
- `active_uv_3d` — 近3天大盘活跃用户数
- `active_uv_7d` — 近7天大盘活跃用户数


### 过滤条件含义

- `WHERE short_play_type <> 6` → 排除特定类型（类型6）的非正常短剧
- `WHERE event_name IN ('app_start', 'app_launch', 'interactive')` → 限定为启动或交互等真正的用户活跃事件
- `WHERE event_name = 'reel_show'` → 限定为短剧曝光（reel_show）事件


### 来源表作用

- `dim.dim_short_play_id_info` — 提供短剧基础属性（名称、集数等）
- `dwm.dwm_user_wide_active_1d` — 提供用户近3天和近7天的活跃基础数据
- `dwd.dwd_flow_app_event_all_view` — 提供短剧曝光明细流水
- `dim.dim_user_account_view` — 提供用户账号基础信息

---

文件：ads/ads_bi_short_play_exposure_3d.sql
层级：ads

## CTE 血缘

### CTE: short_play_info

  [MAIN] `dim.dim_short_play_id_info`
    用到字段：short_play_id, short_play_code, short_play_name, short_play_type, total_episodes, pub_time, language_code
    过滤条件：WHERE short_play_type <> 6

### CTE: wide_active

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：user_id, app_language, dt, event_name
    过滤条件：WHERE event_name IN ('app_start', 'app_launch', 'interactive') AND dt >= DATE_SUB('${date_var}', '2', DAY) AND dt <= '${date_var}'

### CTE: wide_active7

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：user_id, app_language, dt, event_name
    过滤条件：WHERE event_name IN ('app_start', 'app_launch', 'interactive') AND dt >= DATE_SUB('${date_var}', '6', DAY) AND dt <= '${date_var}'

### CTE: reel_show

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, app_language, event_extra, event_name, dt

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, app_language, event_extra, event_name, dt
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '2', DAY) AND dt <= '${date_var}' AND event_name = 'reel_show'

## 最终 SELECT 血缘

  [MAIN] `short_play_info`  别名 `spi`
    用到字段：short_play_id, language_code, short_play_code, short_play_name, total_episodes, pub_time, short_play_type

  [LEFT] 内联子查询 `rwl`
    来源表：wide_active, wide_active

  [LEFT] 内联子查询 `rwl7`
    来源表：wide_active7, wide_active7

**全部来源表**：dim.dim_short_play_id_info | dwm.dwm_user_wide_active_1d | dim.dim_user_account_view | dwd.dwd_flow_app_event_all_view | short_play_info