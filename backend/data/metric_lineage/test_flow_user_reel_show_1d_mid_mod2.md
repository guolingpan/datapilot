# test.test_flow_user_reel_show_1d_mid_mod2

## 业务说明

**定义**：统计特定分桶用户的短视频曝光明细，用于A/B实验分析。

**使用场景**：算法或数据分析师使用，用于评估特定实验组（分桶2）用户的短视频推荐效果或曝光表现。


### 过滤条件含义

- `a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 2` → 筛选短视频曝光事件且用户命中分桶2


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供全量应用端埋点事件明细数据
- `reel_show` — 提取目标事件及特定分桶用户的中间结果

---

文件：test/test_flow_user_reel_show_1d_mid_mod2.sql
层级：test

## CTE 血缘

### CTE: reel_show

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time, event_name
    过滤条件：WHERE a.dt = '2025-08-19' AND a.event_name IN ('reel_show') AND PMOD(user_id, 6) = 2

## 最终 SELECT 血缘

  [MAIN] `reel_show`  别名 `a`
    用到字段：dt, user_id, event_id, server_time, platform, os_version, sys_language, app_language, country_code, app_version, event_extra, event_name

**全部来源表**：dwd.dwd_flow_app_event_all_view | reel_show