# dwm.dwm_flow_user_reel_show_1d_mid

## 业务说明

**定义**：统计每日用户短视频曝光行为，用于短视频流量与推荐效果分析。

**使用场景**：数据分析师和算法工程师使用，用于分析短视频曝光规模及设备特征，评估推荐效果与流量分发效率。


### 过滤条件含义

- `WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_show')` → 仅筛选短视频曝光(reel_show)事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供底层APP全量埋点事件明细数据
- `reel_show` — 提取短视频曝光事件的中间结果

---

文件：dwm/dwm_flow_user_reel_show_1d_mid.sql
层级：dwm

## CTE 血缘

### CTE: reel_show

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_show')

## 最终 SELECT 血缘

  [MAIN] `reel_show`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_show