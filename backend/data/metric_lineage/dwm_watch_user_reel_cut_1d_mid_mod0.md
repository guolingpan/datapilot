# dwm.dwm_watch_user_reel_cut_1d_mid_mod0

## 业务说明

**定义**：统计每日偶数用户的短剧切集行为中间表，用于后续聚合分析。

**使用场景**：数据开发或分析师用于加工短剧播放漏斗、单集流失率等下游指标，辅助内容运营优化短剧质量。


### 过滤条件含义

- `a.event_name IN ('reel_cut') AND PMOD(user_id, 2) = 0` → 筛选切集事件且限定偶数用户ID
- `CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0` → 剔除缺少有效短剧ID的无效数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App全局基础埋点事件明细
- `reel_cut` — 作为中间结果过滤并解析短剧切集行为

---

文件：dwm/dwm_watch_user_reel_cut_1d_mid_mod0.sql
层级：dwm

## CTE 血缘

### CTE: reel_cut

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_cut') AND PMOD(user_id, 2) = 0

## 最终 SELECT 血缘

  [MAIN] `reel_cut`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 /* 过滤掉没有剧code的数据------------- */

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_cut