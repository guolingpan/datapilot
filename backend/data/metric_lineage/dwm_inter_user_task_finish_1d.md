# dwm.dwm_inter_user_task_finish_1d

## 业务说明

**定义**：统计每日用户的任务完成情况，用于分析用户任务参与度。

**使用场景**：产品和运营团队使用，用于评估任务系统的健康度，分析不同平台或地区用户的任务偏好，以优化任务设计。


### 指标含义

- `task_finish_cnt` — 用户单日完成任务的总次数


### 过滤条件含义

- `WHERE dt = '${date_var}' AND event_name IN ('task_finish') AND NOT user_id IS NULL` → 筛选单日内已登录用户的任务完成事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端用户行为埋点明细数据

---

文件：dwm/dwm_inter_user_task_finish_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('task_finish') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view