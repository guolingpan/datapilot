# dwm.dwm_flow_user_reel_show_1d_mid_mod4

## 业务说明

**定义**：统计特定分桶用户（取模为4）的单日短视频曝光中间明细数据。

**使用场景**：供下游数据开发或算法团队使用，用于并行计算、A/B测试分析或特定用户群的短视频推荐效果评估。


### 过滤条件含义

- `a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 4` → 筛选短视频曝光事件且用户ID分桶为4


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端所有基础行为事件明细数据
- `reel_show` — 作为短视频曝光事件的过滤中间结果

---

文件：dwm/dwm_flow_user_reel_show_1d_mid_mod4.sql
层级：dwm

## CTE 血缘

### CTE: reel_show

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 4

## 最终 SELECT 血缘

  [MAIN] `reel_show`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_show