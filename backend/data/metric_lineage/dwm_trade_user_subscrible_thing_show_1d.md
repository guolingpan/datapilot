# dwm.dwm_trade_user_subscrible_thing_show_1d

## 业务说明

**定义**：统计每日用户维度的订阅物品（广告）展示次数及首末次展示时间。

**使用场景**：商业化或运营团队使用，用于分析用户对订阅广告的曝光频次与时间分布，以优化商业化展示策略。


### 指标含义

- `show_cnt` — 用户当日订阅物品（广告）的总展示次数
- `fst_watch_tm` — 用户当日首次看到该广告/物品的时间
- `lst_watch_tm` — 用户当日末次看到该广告/物品的时间


### 过滤条件含义

- `WHERE a.dt = '${date_var}' AND a.event_name = 'subscribe_thing_show'` → 筛选当日的订阅物品展示事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP全量行为事件明细数据
- `order_info` — 提取订阅物品展示事件的中间结果
- `dim.dim_user_account_view` — 关联获取用户账户基础维度信息

---

文件：dwm/dwm_trade_user_subscrible_thing_show_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'subscribe_thing_show'

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, amount, scene, product_id, Monetization_ID, Audience_ID, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20

**输出指标（聚合）**：
  - `show_cnt` = `SUM(1) AS show_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次广告时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次广告时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view