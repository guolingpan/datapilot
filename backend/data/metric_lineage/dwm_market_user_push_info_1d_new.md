# dwm.dwm_market_user_push_info_1d_new

## 业务说明

**定义**：统计每日用户维度的推送发送与打开情况，用于评估推送触达效果。

**使用场景**：市场与运营人员使用，用于分析推送消息的触达率与点击转化，从而优化推送策略，提升用户活跃度。


### 指标含义

- `push_send_cnt` — 用户当日收到推送消息的总次数
- `push_open_cnt` — 用户当日点击打开推送消息的总次数
- `fst_watch_tm` — 用户当日首次收到或打开推送的时间
- `lst_watch_tm` — 用户当日最后一次收到或打开推送的时间


### 过滤条件含义

- `a.event_name IN ('push_send', 'push_open') AND a.platform = 1 OR a.event_name IN ('push_open') AND a.platform = 2` → 筛选特定平台的推送发送与打开事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供客户端上报的推送发送与打开明细
- `dwd.dwd_flow_bs_event_record_view` — 提供服务端记录的iOS推送发送明细
- `dim.dim_user_account_view` — 关联用户的设备、国家等基础属性维度

---

文件：dwm/dwm_market_user_push_info_1d_new.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '2025-10-27' AND (a.event_name IN ('push_send', 'push_open') AND a.platform = 1 OR a.event_name IN ('push_open') AND a.platform = 2)

### CTE: ios_push_send

  [MAIN] `dwd.dwd_flow_bs_event_record_view`  别名 `a`
    用到字段：dt, user_id, event_name, create_time
    过滤条件：WHERE a.dt = '2025-10-27'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：order_info, ios_push_send

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15

**输出指标（聚合）**：
  - `push_send_cnt` = `SUM(CASE WHEN event_name = 'push_send' THEN push_cnt ELSE 0 END) AS push_send_cnt`
  - `push_open_cnt` = `SUM(CASE WHEN event_name = 'push_open' THEN push_cnt ELSE 0 END) AS push_open_cnt`
  - `fst_watch_tm` = `MIN(fst_watch_tm) AS fst_watch_tm /*  当天首次推送时间 */`
  - `lst_watch_tm` = `MAX(lst_watch_tm) AS lst_watch_tm /* 当天末次推送时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | dwd.dwd_flow_bs_event_record_view | dim.dim_user_account_view