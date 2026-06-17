# dwm.dwm_ad_user_ad_revenue_1d

## 业务说明

**定义**：每日用户维度的广告变现收入汇总表，用于分析用户广告价值。

**使用场景**：商业化团队和数据分析师使用，用于评估每日用户维度的广告变现效益、计算LTV及优化广告策略。


### 指标含义

- `revenue_cnt` — 广告变现事件触发总次数
- `ecpm` — 累计eCPM值，特定旧版本做了百万分位换算
- `fst_revenue_tm` — 当天首次产生广告收益的时间
- `lst_revenue_tm` — 当天末次产生广告收益的时间


### 过滤条件含义

- `a.event_name = 'ad_revenue'` → 仅筛选广告变现（收益）事件
- `is_valid_report_v3 = 1 AND TRIM(campaign_id) <> ''` → 筛选V3有效且有计划ID的广告
- `is_valid_report_v5 = 1 AND TRIM(campaign_id) <> ''` → 筛选V5有效且有计划ID的广告


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供基础广告变现事件明细数据
- `dim.dim_user_account_view` — 关联补充用户基础属性与账号信息
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告投放归因与匹配信息

---

文件：dwm/dwm_ad_user_ad_revenue_1d.sql
层级：dwm

## CTE 血缘

### CTE: ad_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'ad_revenue'

## 最终 SELECT 血缘

  [MAIN] `ad_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, type, ad_placement, ad_placement_type, ad_unit_name, ad_unit_id, ad_platform, ad_mediation_name, ad_mediation_name_abbr, level_num, level_type, short_play_code, episode, server_time, event_id, event_name, event_extra

  [LEFT] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

  [LEFT] 内联子查询 `adm`
    来源表：dwd.dwd_ad_bs_ad_match_view
    过滤条件：is_valid_report_v3 = 1 AND TRIM(campaign_id) <> '') AS t

  [LEFT] 内联子查询 `adm5`
    来源表：dwd.dwd_ad_bs_ad_match_view
    过滤条件：is_valid_report_v5 = 1 AND TRIM(campaign_id) <> '') AS t

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20 / 21 / 22 / 23 / 24 / 25 / 26 / 27 / 28 / 29 / 30 / 31 / 32 / 33

**输出指标（聚合）**：
  - `revenue_cnt` = `SUM(1) AS revenue_cnt`
  - `ecpm` = `SUM(CASE WHEN app_version IN ('1.0.9', '1.1.0') THEN ecpm / NULLIF(1000000, 0) ELSE ecpm END) AS ecpm`
  - `fst_revenue_tm` = `MIN(server_time) AS fst_revenue_tm /*  当天首次广告时间 */`
  - `lst_revenue_tm` = `MAX(server_time) AS lst_revenue_tm /* 当天末次广告时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | ad_info | dim.dim_user_account_view