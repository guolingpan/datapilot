# dim.dim_admob_amt_fix_rate_info

## 业务说明

**定义**：统计Admob广告收入修正比例，用于校准打点与结算收入差异。

**使用场景**：商业化分析师使用，用于在下游ROI和LTV报表中，将客户端预估广告收入校准为真实结算收入。


### 过滤条件含义

- `a.event_name IN ('ad_revenue')` → 仅筛选客户端上报的广告收入事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供客户端打点的预估广告收入数据
- `dwd.dwd_ad_mg_admob_income_view` — 提供Admob平台实际结算的广告收入数据

---

文件：dim/dim_admob_amt_fix_rate_info.sql
层级：dim

## CTE 血缘

### CTE: ad_revenue

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, user_id, event_extra, app_version, event_name, event_id, server_time
    过滤条件：WHERE a.dt >= '${date_var}' AND a.dt <= '${date_var}' AND a.event_name IN ('ad_revenue')

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_ad_mg_admob_income_view
    过滤条件：dt >= '${date_var}' AND dt <= '${date_var}'

  [INNER] 内联子查询 `b`
    来源表：ad_revenue
    过滤条件：a.dt  =  '${date_var}'  */

**全部来源表**：dwd.dwd_flow_app_event_all_view