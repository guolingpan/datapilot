# dwm.dwm_user_wide_event_all_ret_1d

## 业务说明

**定义**：统计App用户每日首次和末次活跃时间，作为留存和活跃分析的中间层数据。

**使用场景**：数据分析师和数仓开发使用，用于计算用户日活时长、留存率等指标，辅助产品运营评估用户粘性。


### 指标含义

- `fst_tm` — 用户当日首次触发App事件的服务器时间
- `lst_tm` — 用户当日最后一次触发App事件的服务器时间


### 过滤条件含义

- `WHERE dt = '${date_var}' AND NOT user_id IS NULL` → 限定统计日期并剔除无用户ID的匿名事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端全量用户行为事件明细数据
- `a` — 过滤后的有效用户事件中间结果

---

文件：dwm/dwm_user_wide_event_all_ret_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, user_id, server_time, event_id, event_name
    过滤条件：WHERE dt = '${date_var}' AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] `a`

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `fst_tm` = `MIN(server_time) AS fst_tm`
  - `lst_tm` = `MAX(server_time) AS lst_tm`

**全部来源表**：dwd.dwd_flow_app_event_all_view | a