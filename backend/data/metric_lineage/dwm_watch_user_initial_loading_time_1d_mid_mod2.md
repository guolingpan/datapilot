# dwm.dwm_watch_user_initial_loading_time_1d_mid_mod2

## 业务说明

**定义**：统计手表端用户首次加载时长（分片2），用于App启动性能监控。

**使用场景**：客户端研发与性能优化团队使用，用于监控手表App启动加载耗时，评估版本性能并指导优化。


### 指标含义

- `initial_loading_time` — 手表App首次加载耗时，基于事件去重后统计


### 过滤条件含义

- `a.event_name = 'initial_loading_time'` → 仅筛选“首次加载时长”埋点事件
- `PMOD(user_id, 4) = 2` → 按用户ID取模分片，取第2片数据
- `QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name` → 按事件ID去重，确保埋点数据唯一性


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端所有埋点事件的明细流水数据

---

文件：dwm/dwm_watch_user_initial_loading_time_1d_mid_mod2.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：a.dt = '${date_var}' AND a.event_name = 'initial_loading_time' AND PMOD(user_id, 4) = 2 QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name

**全部来源表**：