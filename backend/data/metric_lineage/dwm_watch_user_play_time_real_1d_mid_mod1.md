# dwm.dwm_watch_user_play_time_real_1d_mid_mod1

## 业务说明

**定义**：统计单日奇数用户的短剧真实播放时长，作为后续汇总的中间表。

**使用场景**：数据开发用于分片计算大盘或单剧的真实播放时长等指标，优化底层计算性能。


### 过滤条件含义

- `a.event_name IN ('play_time_real')` → 筛选真实播放时长埋点事件
- `PMOD(user_id, 2) = 1` → 筛选奇数用户进行数据分片
- `GET_JSON_OBJECT(event_extra, '$.reel_id') > 0` → 过滤未关联短剧的无效数据
- `ROUND(GET_JSON_OBJECT(event_extra, '$.seconds')) > 0` → 过滤播放时长为0的无效数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端用户行为事件明细
- `play_time_real` — 清洗后的真实播放事件中间集

---

文件：dwm/dwm_watch_user_play_time_real_1d_mid_mod1.sql
层级：dwm

## CTE 血缘

### CTE: play_time_real

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('play_time_real') AND PMOD(user_id, 2) = 1

## 最终 SELECT 血缘

  [MAIN] `play_time_real`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE GET_JSON_OBJECT(event_extra, '$.reel_id') > 0 /* 过滤掉没有剧code的数据------------- */ AND ROUND(GET_JSON_OBJECT(event_extra, '$.seconds')) > 0

**全部来源表**：dwd.dwd_flow_app_event_all_view | play_time_real