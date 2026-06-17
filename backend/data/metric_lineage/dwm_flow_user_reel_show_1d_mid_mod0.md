# dwm.dwm_flow_user_reel_show_1d_mid_mod0

## 业务说明

**定义**：每日短剧/视频曝光事件的用户明细分片中间表（取模为0）。

**使用场景**：数据开发用于下游短剧曝光相关指标的分片并行计算，提升海量数据下的汇总效率。


### 过滤条件含义

- `a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 0` → 筛选短剧曝光事件并按用户ID分片


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App全量埋点事件明细数据
- `reel_show` — 临时存储过滤后的短剧曝光分片数据

---

文件：dwm/dwm_flow_user_reel_show_1d_mid_mod0.sql
层级：dwm

## CTE 血缘

### CTE: reel_show

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 0

## 最终 SELECT 血缘

  [MAIN] `reel_show`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_show