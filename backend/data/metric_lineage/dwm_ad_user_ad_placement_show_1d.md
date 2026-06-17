# dwm.dwm_ad_user_ad_placement_show_1d

## 业务说明

**定义**：统计每日用户粒度的广告位展示次数及首末次时间。

**使用场景**：商业化及运营团队使用，用于分析用户广告观看频次与时间分布，评估广告位价值及用户广告疲劳度。


### 指标含义

- `show_cnt` — 用户当天在该维度的广告展示总次数
- `fst_watch_tm` — 用户当天首次看到该广告的具体时间
- `lst_watch_tm` — 用户当天最后一次看到该广告的时间


### 过滤条件含义

- `a.event_name = 'ad_placement_show' AND app_version <> '1.0'` → 限定广告展示事件并排除1.0老版本


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户基础的广告展示行为明细数据
- `order_info` — 过滤后的有效广告展示事件中间数据集
- `dim.dim_user_account_view` — 关联获取用户设备、国家等基础属性维度

---

文件：dwm/dwm_ad_user_ad_placement_show_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'ad_placement_show' AND app_version <> '1.0'

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, ad_placement, short_play_code, episode, type, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19

**输出指标（聚合）**：
  - `show_cnt` = `SUM(1) AS show_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次广告时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次广告时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view