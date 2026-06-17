# dwm.dwm_watch_user_play_time_real_1d_mid_mod0

## 业务说明

**定义**：统计单日部分用户（分片0）的真实剧集播放时长中间表。

**使用场景**：供下游数仓模型使用，用于汇总全量用户播放时长与活跃度，通过分片解决计算倾斜。


### 指标含义

- `seconds` — 用户单日观看某部剧集的实际有效播放总时长（秒）


### 过滤条件含义

- `a.event_name IN ('play_time_real')` → 仅筛选真实播放时长埋点事件
- `PMOD(user_id, 2) = 0` → 按用户ID取模，提取分片0的数据
- `GET_JSON_OBJECT(event_extra, '$.reel_id') > 0` → 过滤掉未关联具体剧集的无效数据
- `ROUND(GET_JSON_OBJECT(event_extra, '$.seconds')) > 0` → 过滤掉播放时长为0的无效数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供底层所有应用埋点事件明细数据
- `play_time_real` — 提取真实播放事件并按用户分片的中间集

---

文件：dwm/dwm_watch_user_play_time_real_1d_mid_mod0.sql
层级：dwm

## CTE 血缘

### CTE: play_time_real

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('play_time_real') AND PMOD(user_id, 2) = 0

## 最终 SELECT 血缘

  [MAIN] `play_time_real`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE GET_JSON_OBJECT(event_extra, '$.reel_id') > 0 /* 过滤掉没有剧code的数据------------- */ AND ROUND(GET_JSON_OBJECT(event_extra, '$.seconds')) > 0

**全部来源表**：dwd.dwd_flow_app_event_all_view | play_time_real