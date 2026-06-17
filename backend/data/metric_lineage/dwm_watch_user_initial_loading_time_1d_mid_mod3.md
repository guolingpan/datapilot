# dwm.dwm_watch_user_initial_loading_time_1d_mid_mod3

## 业务说明

**定义**：统计手表端用户首次加载时长（取模分片3），用于App性能监控。

**使用场景**：客户端研发与性能优化团队使用，用于监控和分析手表App启动加载性能，辅助技术优化决策。


### 指标含义

- `initial_loading_time` — 用户打开App的首次加载耗时
- `user_count` — 触发首次加载的去重用户数


### 过滤条件含义

- `a.event_name = 'initial_loading_time'` → 仅筛选首次加载时长埋点事件
- `PMOD(user_id, 4) = 3` → 按用户ID取模，提取第3分片数据
- `QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name` → 按事件ID去重，确保事件唯一性


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端基础埋点事件明细数据

---

文件：dwm/dwm_watch_user_initial_loading_time_1d_mid_mod3.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：a.dt = '${date_var}' AND a.event_name = 'initial_loading_time' AND PMOD(user_id, 4) = 3 QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name

**全部来源表**：