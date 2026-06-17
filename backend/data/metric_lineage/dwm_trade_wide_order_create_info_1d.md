# dwm.dwm_trade_wide_order_create_info_1d

## 业务说明

**定义**：每日订单创建宽表，统计各维度订单创建、失败、取消次数及金额。

**使用场景**：产品运营和交易分析师使用，用于监控订单转化漏斗、评估不同版本支付表现及排查创单失败原因。


### 指标含义

- `pay_amt` — 订单创建总金额（区分平台和APP版本计算口径）
- `order_create_cnt` — 订单创建总次数（区分平台和APP版本计算口径）
- `order_create_fail_cnt` — 订单创建失败的总次数
- `order_create_cancel_cnt` — 订单创建取消的总次数
- `fst_watch_tm` — 当天首次发生订单相关行为的时间
- `lst_watch_tm` — 当天末次发生订单相关行为的时间


### 过滤条件含义

- `a.event_name IN ('order_show', 'order_create', 'order_create_fail', 'order_create_cancel')` → 仅筛选订单曝光、创建、失败和取消事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端订单相关行为明细数据
- `dim.dim_user_account_view` — 提供用户账号基础属性及设备信息

---

文件：dwm/dwm_trade_wide_order_create_info_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('order_show', 'order_create', 'order_create_fail', 'order_create_cancel')

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, scene, product_id, sku, short_play_code, episode, template_id, order_platform, sort, payment_method, lock_begin, type, activity_id, activity_name, h5_address, h5_link_id, coupon_id, resource_bit_id, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20 / 21 / 22 / 23 / 24 / 25 / 26 / 27 / 28 / 29 / 30 / 31 / 32

**输出指标（聚合）**：
  - `pay_amt` = `SUM(CASE WHEN a.platform = 2 AND VERSION_COMPARE(a.app_version, '1.6.5') < 0 AND a.event_name = 'order_create' THEN amount WHEN a.platform = 2 AND VERSION_COMPARE(a.app_version, '1.6.5') >= 0 AND a.ev`
  - `order_create_cnt` = `SUM(CASE WHEN a.platform = 2 AND VERSION_COMPARE(a.app_version, '1.6.5') < 0 AND a.event_name = 'order_create' THEN 1 WHEN a.platform = 2 AND VERSION_COMPARE(a.app_version, '1.6.5') >= 0 AND a.event_n`
  - `order_create_fail_cnt` = `SUM(CASE WHEN event_name = 'order_create_fail' THEN 1 ELSE 0 END) AS order_create_fail_cnt`
  - `order_create_cancel_cnt` = `SUM(CASE WHEN event_name = 'order_create_cancel' THEN 1 ELSE 0 END) AS order_create_cancel_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次订单时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次订单时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view