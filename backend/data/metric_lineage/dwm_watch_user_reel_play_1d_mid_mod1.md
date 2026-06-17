# dwm.dwm_watch_user_reel_play_1d_mid_mod1

## 业务说明

**定义**：统计每日奇数用户的短剧播放行为，作为后续指标计算的中间表。

**使用场景**：数据开发或分析师用于进一步计算短剧播放量、用户留存等核心业务指标的底层依赖表。


### 过滤条件含义

- `a.event_name IN ('reel_play') AND PMOD(user_id, 2) = 1` → 筛选短剧播放事件并取奇数用户ID分片
- `CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0` → 剔除未关联具体短剧ID的无效播放记录


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端基础埋点事件明细数据
- `reel_play` — 提取并解析有效的短剧播放事件

---

文件：dwm/dwm_watch_user_reel_play_1d_mid_mod1.sql
层级：dwm

## CTE 血缘

### CTE: reel_play

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_play') AND PMOD(user_id, 2) = 1

## 最终 SELECT 血缘

  [MAIN] `reel_play`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 /* 过滤掉没有剧code的数据------------- */

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_play