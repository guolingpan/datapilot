# dwm.dwm_flow_user_reel_show_1d_mid_mod5

## 业务说明

**定义**：每日特定分桶用户（尾号5）的短视频曝光明细中间表。

**使用场景**：供下游数据模型或AB实验分析使用，用于评估特定分桶用户的短视频曝光表现。


### 过滤条件含义

- `a.event_name IN ('reel_show')` → 筛选短视频（reel）曝光事件
- `PMOD(user_id, 6) = 5` → 筛选特定分桶用户（用于AB实验等）


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供全量APP端流量事件明细数据
- `reel_show` — 提取目标曝光事件及分桶用户的中间结果

---

文件：dwm/dwm_flow_user_reel_show_1d_mid_mod5.sql
层级：dwm

## CTE 血缘

### CTE: reel_show

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 5

## 最终 SELECT 血缘

  [MAIN] `reel_show`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_show