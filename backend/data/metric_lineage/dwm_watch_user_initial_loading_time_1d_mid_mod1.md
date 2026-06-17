# dwm.dwm_watch_user_initial_loading_time_1d_mid_mod1

## 业务说明

**定义**：统计App用户初始加载时间的每日汇总中间表（分片1）。

**使用场景**：客户端性能优化团队使用，用于监控App启动或视频初始加载的性能表现，评估加载速度优化效果。


### 指标含义

- `initial_loading_time` — 用户初始加载耗时，按事件ID去重后的有效值


### 过滤条件含义

- `a.event_name = 'initial_loading_time'` → 仅筛选初始加载事件
- `PMOD(user_id, 4) = 1` → 按用户ID分片(取分片1)以优化计算
- `QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name` → 按事件ID去重，保证数据唯一性


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端埋点事件的底层明细数据

---

文件：dwm/dwm_watch_user_initial_loading_time_1d_mid_mod1.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：a.dt = '${date_var}' AND a.event_name = 'initial_loading_time' AND PMOD(user_id, 4) = 1 QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name

**全部来源表**：