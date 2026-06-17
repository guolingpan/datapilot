# dwm.dwm_ad_user_ad_real_impressions_1d

## 业务说明

**定义**：统计每日用户广告真实曝光次数及首末次时间，用于广告变现分析。

**使用场景**：商业化与运营团队使用，分析各短剧、广告位及用户的广告曝光频次与时间分布，以优化广告变现策略。


### 指标含义

- `show_cnt` — 用户当天的广告真实曝光总次数
- `fst_watch_tm` — 用户当天首次触发广告真实曝光的时间
- `lst_watch_tm` — 用户当天最后一次触发广告真实曝光的时间


### 过滤条件含义

- `a.event_name = 'ad_real_impressions'` → 仅筛选广告真实曝光事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端内所有事件的底层明细数据
- `order_info` — 过滤出的当日广告真实曝光事件明细
- `dim.dim_user_account_view` — 关联获取用户账户的基础维度信息

---

文件：dwm/dwm_ad_user_ad_real_impressions_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'ad_real_impressions'

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, ad_placement, ad_unit_name, ad_unit_id, admob_pam_mediation_group_name, admob_pam_group_key, admob_pam_group_value, short_play_code, episode, ad_platform, ad_mediation_name, lock_begin, type, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20 / 21 / 22 / 23 / 24 / 25 / 26 / 27

**输出指标（聚合）**：
  - `show_cnt` = `SUM(1) AS show_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次广告时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次广告时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view