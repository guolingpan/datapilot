# dwd.dwd_platform_report_tmp_1d

## 业务说明

**定义**：每日平台报表基础明细，整合用户活跃、新增与广告投放数据。

**使用场景**：数据分析师和运营团队使用，作为下游汇总报表的数据源，用于分析每日广告投放ROI与用户活跃转化。


### 过滤条件含义

- `event_name IN ('active_user', 'app_launch', 'app_start', 'interactive', 'interactive_by_push')` → 筛选App启动及核心活跃交互事件
- `t.create_time >= '${date_var}' AND t.create_time < DATE_ADD('${date_var}', '1', 'DAY')` → 筛选当日新注册/创建的用户


### 来源表作用

- `src.src_app_event_all` — 提供App端用户活跃与启动行为明细
- `ods.ods_bs_user` — 提供用户基础属性及注册时间信息
- `ods.ods_mg_click_ad_lp` — 提供广告落地页的点击行为明细
- `ods.ods_mg_ad_daily_report` — 提供广告平台的每日投放表现数据
- `ods.ods_mg_campaign` — 提供广告计划的维度属性信息

---

文件：dwd/dwd_platform_report_tmp_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：src.src_app_event_all, ods.ods_bs_user
    过滤条件：event_name IN ('active_user', 'app_launch', 'app_start', 'interactive', 'interactive_by_push') AND day = '${date_var}'

  [LEFT] 内联子查询 `t2`
    来源表：ods.ods_mg_click_ad_lp
    过滤条件：TO_DATE(HOURS_ADD(t.create_time, 8)) = '${date_var}'

  [LEFT] 内联子查询 `t3`
    来源表：ods.ods_mg_ad_daily_report
    过滤条件：stat_time_day = '${date_var}') AS report LEFT JOIN ods.ods_mg_campaign AS hi_campaign ON

  [LEFT] 内联子查询 `t4`
    来源表：ods.ods_bs_user
    过滤条件：t.create_time >= '${date_var}' AND t.create_time < DATE_ADD('${date_var}', '1', 'DAY')

  [LEFT] 内联子查询 `t5`

**全部来源表**：