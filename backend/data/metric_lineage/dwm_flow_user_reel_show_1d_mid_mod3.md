# dwm.dwm_flow_user_reel_show_1d_mid_mod3

## 业务说明

**定义**：统计特定分桶用户(取模为3)的短视频曝光明细，供下游汇总使用。

**使用场景**：数据开发和分析师使用，用于分布式计算或A/B实验中特定分桶用户的短视频曝光指标汇总与分析。


### 过滤条件含义

- `a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 3` → 筛选短视频曝光事件且用户ID按6取模为3


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端所有行为事件的底层明细数据
- `reel_show` — 提取目标曝光事件及特定分桶的中间结果

---

文件：dwm/dwm_flow_user_reel_show_1d_mid_mod3.sql
层级：dwm

## CTE 血缘

### CTE: reel_show

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 3

## 最终 SELECT 血缘

  [MAIN] `reel_show`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_show