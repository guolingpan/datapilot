# dwm.dwm_user_wide_event_all_1d

## 业务说明

**定义**：统计每日用户各类事件的首次与末次触发时间，用于用户行为分析。

**使用场景**：数据分析师和算法工程师使用，用于分析用户活跃时段、计算事件转化间隔，辅助精细化运营与推荐策略制定。


### 指标含义

- `fst_tm` — 用户当日首次触发该行为事件的服务器时间
- `lst_tm` — 用户当日末次触发该行为事件的服务器时间


### 过滤条件含义

- `WHERE dt = '${date_var}' AND NOT user_id IS NULL` → 限定当日数据并排除未登录的匿名用户


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP全量用户行为事件明细数据
- `a` — 过滤后的当日有效用户事件明细中间结果

---

文件：dwm/dwm_user_wide_event_all_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, user_id, server_time, country_code, platform, event_id, event_name
    过滤条件：WHERE dt = '${date_var}' AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] `a`

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `fst_tm` = `MIN(server_time) AS fst_tm`
  - `lst_tm` = `MAX(server_time) AS lst_tm`

**全部来源表**：dwd.dwd_flow_app_event_all_view | a