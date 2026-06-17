# dwm.dwm_market_ios_user_push_send_1d

## 业务说明

**定义**：统计iOS用户每日推送发送次数及首末次时间，用于营销分析。

**使用场景**：营销运营人员使用，用于监控iOS渠道每日推送触达情况，评估并优化推送频率与策略。


### 指标含义

- `push_send_cnt` — 用户当日接收到的推送总次数
- `fst_watch_tm` — 用户当日接收到首条推送的具体时间
- `lst_watch_tm` — 用户当日接收到最后一条推送的具体时间


### 来源表作用

- `dwd.dwd_flow_bs_event_record_view` — 提供底层用户行为事件(推送发送)明细
- `order_info` — 提取当日推送事件明细的中间数据集
- `dim.dim_user_account_view` — 关联获取用户国家、设备等基础维度信息

---

文件：dwm/dwm_market_ios_user_push_send_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_bs_event_record_view`  别名 `a`
    用到字段：dt, user_id, event_name, create_time, event_extra
    过滤条件：WHERE a.dt = '2025-10-27'

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, push_id, title, content, short_play_code, create_time, event_name, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, create_time, device_id, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 /* ,15,16,17,18,19 */

**输出指标（聚合）**：
  - `push_send_cnt` = `COUNT(*) AS push_send_cnt`
  - `fst_watch_tm` = `MIN(a.create_time) AS fst_watch_tm /*  当天首次推送时间 */`
  - `lst_watch_tm` = `MAX(a.create_time) AS lst_watch_tm /* 当天末次推送时间 */`

**全部来源表**：dwd.dwd_flow_bs_event_record_view | order_info | dim.dim_user_account_view