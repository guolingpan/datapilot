# dwm.dwm_watch_user_play_time_real_1d_mid

## 业务说明

**定义**：统计每日用户观看短剧的实际播放时长中间层数据。

**使用场景**：供下游ADS层计算单剧总播放时长、用户人均观看时长等核心活跃与内容消费指标。


### 指标含义

- `seconds` — 实际播放时长（秒），基于埋点上报时长取整


### 过滤条件含义

- `a.event_name IN ('play_time_real')` → 仅筛选“实际播放时长”的埋点事件
- `GET_JSON_OBJECT(event_extra, '$.reel_id') > 0` → 过滤掉没有关联具体短剧的异常数据
- `ROUND(GET_JSON_OBJECT(event_extra, '$.seconds')) > 0` → 过滤掉播放时长为0的无效播放记录


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供底层所有APP埋点事件的明细数据
- `play_time_real` — 提取并清洗出的实际播放事件临时数据集

---

文件：dwm/dwm_watch_user_play_time_real_1d_mid.sql
层级：dwm

## CTE 血缘

### CTE: play_time_real

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('play_time_real')

## 最终 SELECT 血缘

  [MAIN] `play_time_real`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE GET_JSON_OBJECT(event_extra, '$.reel_id') > 0 /* 过滤掉没有剧code的数据------------- */ AND ROUND(GET_JSON_OBJECT(event_extra, '$.seconds')) > 0

**全部来源表**：dwd.dwd_flow_app_event_all_view | play_time_real