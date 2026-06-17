# ads.ads_bi_click_task_group_info_mid

## 业务说明

**定义**：统计APP任务组点击行为的中间汇总数据，支撑BI报表分析。

**使用场景**：产品与运营团队用于监控各任务组的点击活跃度，评估任务吸引力并优化APP内任务分发策略。


### 指标含义

- `click_pv` — 任务组的总点击次数
- `click_uv` — 点击任务组的去重独立用户数


### 过滤条件含义

- `dt >= DATE_SUB('${date_var}', '1', DAY) AND dt <` → 限定统计时间范围为最近一天


### 来源表作用

- `dim.dim_user_account_view` — 关联用户账号基础属性维度
- `dwd.dwd_flow_app_event_all_view` — 提供APP端点击行为事件明细

---

文件：ads/ads_bi_click_task_group_info_mid.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：dim.dim_user_account_view, dwd.dwd_flow_app_event_all_view
    过滤条件：dt >= DATE_SUB('${date_var}', '1', DAY) AND dt <

**全部来源表**：