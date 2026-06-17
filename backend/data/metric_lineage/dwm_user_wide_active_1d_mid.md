# dwm.dwm_user_wide_active_1d_mid

## 业务说明

**定义**：统计每日App活跃用户的中间宽表，用于支撑用户活跃度分析。

**使用场景**：运营和产品团队使用，用于分析App日活（DAU）、用户粘性及活跃趋势，辅助制定用户促活策略。


### 过滤条件含义

- `a.dt = '${date_var}' AND a.event_name IN ('app_start', 'app_launch', 'interactive', 'active', 'active_user') QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name` → 筛选App启动及交互等活跃事件并按事件去重


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端所有用户行为事件明细数据

---

文件：dwm/dwm_user_wide_active_1d_mid.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：a.dt = '${date_var}' AND a.event_name IN ('app_start', 'app_launch', 'interactive', 'active', 'active_user') QUALIFY ROW_NUMBER() OVER (PARTITION BY a.dt, a.event_id, a.event_name

**全部来源表**：