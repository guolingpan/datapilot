# dwm.dwm_inter_user_task_click_1d

## 业务说明

**定义**：统计每日用户任务点击汇总数据，用于分析任务参与度。

**使用场景**：产品和运营使用。评估任务模块吸引力，分析各平台或地区用户的任务参与情况，辅助优化任务设计。


### 指标含义

- `click_cnt` — 单日内该用户点击任务的累计次数


### 过滤条件含义

- `WHERE dt = '${date_var}' AND event_name IN ('task_click') AND NOT user_id IS NULL` → 筛选任务点击事件，排除未登录的匿名用户


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端全量用户行为事件明细数据

---

文件：dwm/dwm_inter_user_task_click_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('task_click') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view