# dwm.dwm_watch_user_initial_loading_time_1d_mid_mod0

## 业务说明

**定义**：统计每日App用户首次加载耗时（分片0），用于监控端侧启动性能。

**使用场景**：客户端研发与性能优化团队使用，用于评估App启动速度与加载耗时，定位性能瓶颈以优化用户体验。


### 指标含义

- `initial_loading_time` — 用户首次加载耗时，基于埋点事件上报的值计算


### 过滤条件含义

- `a.event_name = 'initial_loading_time'` → 仅筛选首次加载时间埋点事件
- `PMOD(user_id, 4) = 0` → 按用户ID取模分片，取第0份数据
- `QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name` → 按事件ID去重，防止重复计算


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端所有埋点事件明细数据

---

文件：dwm/dwm_watch_user_initial_loading_time_1d_mid_mod0.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：a.dt = '${date_var}' AND a.event_name = 'initial_loading_time' AND PMOD(user_id, 4) = 0 QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name

**全部来源表**：