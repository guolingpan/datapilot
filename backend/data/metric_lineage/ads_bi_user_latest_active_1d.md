# ads.ads_bi_user_latest_active_1d

## 业务说明

**定义**：统计每日用户的最近一次启动信息，用于分析用户活跃度。

**使用场景**：运营和产品团队使用，用于监控日活用户规模，分析活跃时间分布，制定促活策略。


### 指标含义

- `latest_active_time` — 用户当日最后一次打开APP的时间


### 过滤条件含义

- `a.event_name = 'app_start'` → 筛选APP启动事件代表用户活跃
- `QUALIFY ROW_NUMBER() OVER (PARTITION BY a.user_id` → 获取每个用户当日最后一次活跃记录


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户APP端行为事件明细数据

---

文件：ads/ads_bi_user_latest_active_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：a.dt = '${date_var}' AND a.event_name = 'app_start' QUALIFY ROW_NUMBER() OVER (PARTITION BY a.user_id

**全部来源表**：