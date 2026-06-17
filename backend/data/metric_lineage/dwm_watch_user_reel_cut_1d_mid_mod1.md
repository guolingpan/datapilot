# dwm.dwm_watch_user_reel_cut_1d_mid_mod1

## 业务说明

**定义**：统计单日特定用户群(取模1)的短剧切集行为中间表。

**使用场景**：供下游数据模型使用，用于分析特定分群用户的短剧观看、切集行为，辅助内容推荐与分发策略调整。


### 过滤条件含义

- `a.event_name IN ('reel_cut') AND PMOD(user_id, 2) = 1` → 筛选短剧切集事件及特定用户群
- `CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0` → 剔除未关联有效短剧ID的脏数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App全局基础埋点事件明细
- `reel_cut` — 暂存初步过滤后的短剧切集事件

---

文件：dwm/dwm_watch_user_reel_cut_1d_mid_mod1.sql
层级：dwm

## CTE 血缘

### CTE: reel_cut

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_cut') AND PMOD(user_id, 2) = 1

## 最终 SELECT 血缘

  [MAIN] `reel_cut`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 /* 过滤掉没有剧code的数据------------- */

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_cut