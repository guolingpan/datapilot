# dwm.dwm_watch_user_reel_play_1d_mid_mod0

## 业务说明

**定义**：统计每日短剧有效播放事件的中间表（用户ID偶数分片）。

**使用场景**：数据开发与分析师使用，作为计算短剧播放量、播放人数等核心指标的底层依赖，提升下游计算效率。


### 过滤条件含义

- `a.event_name IN ('reel_play') AND PMOD(user_id, 2) = 0` → 筛选短剧播放事件及用户ID偶数分片
- `CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0` → 过滤缺失短剧ID的无效播放数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端用户行为事件明细数据
- `reel_play` — 清洗后的短剧播放事件临时数据集

---

文件：dwm/dwm_watch_user_reel_play_1d_mid_mod0.sql
层级：dwm

## CTE 血缘

### CTE: reel_play

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_play') AND PMOD(user_id, 2) = 0

## 最终 SELECT 血缘

  [MAIN] `reel_play`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name
    过滤条件：WHERE CAST(JSON_EXTRACT(PARSE_JSON(event_extra), '$.reel_id') AS INT) > 0 /* 过滤掉没有剧code的数据------------- */

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_play