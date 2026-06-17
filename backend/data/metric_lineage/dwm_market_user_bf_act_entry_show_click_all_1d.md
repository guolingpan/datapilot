# dwm.dwm_market_user_bf_act_entry_show_click_all_1d

## 业务说明

**定义**：统计单日用户粒度的活动入口曝光与点击汇总数据，用于营销活动效果分析。

**使用场景**：营销运营和产品经理使用，用于分析活动入口的曝光点击转化效果，优化活动推送策略和入口位置。


### 指标含义

- `show_click_cnt` — 活动入口的曝光或点击总次数
- `fst_tm` — 当天首次推送或触达的时间
- `lst_tm` — 当天末次推送或触达的时间


### 过滤条件含义

- `a.event_name IN ('bf_act_entry_show_all', 'bf_act_entry_click_all')` → 仅筛选活动入口的曝光和点击事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端活动入口曝光与点击明细
- `order_info` — 过滤后的活动曝光点击中间结果
- `dim.dim_user_account_view` — 关联获取用户账户基础维度信息

---

文件：dwm/dwm_market_user_bf_act_entry_show_click_all_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('bf_act_entry_show_all', 'bf_act_entry_click_all')

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, event_name, platform, os_version, sys_language, app_language, country_code, app_version, scene, resource_bit_id, module_id, position_id, skip_type, activity_name, activity_id, h5_address, audience_id, short_play_code, event_id, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20 / 21 / 22 / 23 / 24 / 25 / 26

**输出指标（聚合）**：
  - `show_click_cnt` = `COUNT(1) AS show_click_cnt`
  - `fst_tm` = `MIN(server_time) AS fst_tm /*  当天首次推送时间 */`
  - `lst_tm` = `MAX(server_time) AS lst_tm /* 当天末次推送时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view