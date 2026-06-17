# dwm.dwm_flow_user_reel_show_1d_mid_mod1

## 业务说明

**定义**：每日短视频曝光事件明细，按用户ID取模分片1，用于中间汇总。

**使用场景**：数据开发或分析师用于下游短视频曝光指标的分布式汇总计算或抽样分析，提升计算效率。


### 过滤条件含义

- `a.event_name IN ('reel_show')` → 仅筛选短视频曝光事件
- `PMOD(user_id, 6) = 1` → 按用户ID取模抽样，提取第1份数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端所有埋点事件的基础明细
- `reel_show` — 过滤特定事件与用户分片的中间结果

---

文件：dwm/dwm_flow_user_reel_show_1d_mid_mod1.sql
层级：dwm

## CTE 血缘

### CTE: reel_show

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 1

## 最终 SELECT 血缘

  [MAIN] `reel_show`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_show