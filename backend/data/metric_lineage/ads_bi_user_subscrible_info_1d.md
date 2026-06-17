# ads.ads_bi_user_subscrible_info_1d

## 业务说明

**定义**：每日用户活跃、新增及订阅转化情况的综合统计报表。

**使用场景**：供运营和产品团队监控每日新增转化、会员活跃度及续订情况，优化增长与变现策略。


### 指标含义

- `activer_unt` — 当日活跃用户去重数
- `interactive_unt` — 当日发生互动行为的用户去重数
- `new_user_v3_cnt` — 当日新增注册用户去重数
- `all_subscrible` — 当日总订阅次数或金额汇总
- `subscrible_unt` — 当日发生订阅行为的用户去重数
- `member_subscrible_unt` — 当日会员订阅用户去重数
- `member_active_unt` — 当日有效会员中的活跃用户去重数
- `member_interactive_unt` — 当日有效会员中的互动用户去重数
- `new_user_v3_subscrible_unt` — 当日新增用户中发生订阅的用户去重数
- `renewal_subscrible_unt` — 当日发生续订行为的用户去重数


### 过滤条件含义

- `WHERE TO_DATE(end_time) >= '${date_var}' AND TO_DATE(start_time) <= '${date_var}'` → 筛选统计日期当天处于有效订阅期内的用户
- `WHERE dt <= '${date_var}'` → 筛选统计日期及之前的历史注册用户


### 来源表作用

- `dim.dim_user_account_view` — 提供用户基础属性及账号维度信息
- `ads.ads_wide_user_create_v3_1d` — 提供用户注册新增及渠道归因信息
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅状态及有效期信息
- `dwm.dwm_user_wide_active_1d` — 提供用户当日活跃及行为事件信息
- `dwm.dwm_trade_wide_order_create_info_1d` — 提供用户当日下单及交易状态信息

---

文件：ads/ads_bi_user_subscrible_info_1d.sql
层级：ads

## CTE 血缘

### CTE: user_info

  [MAIN] `dim.dim_user_account_view`  别名 `a`
    用到字段：user_id, country_code, platform, subscrible_type, dt, match_id, os_version, app_language, app_version, campaign_id, campaign_name, channel, short_play_code, optimizer_group_id, optimizer, invest, end_time, start_time, event_name, order_create_cnt, order_create_fail_cnt, order_create_cancel_cnt, sku_id

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, user_id, match_id, os_version, app_language, app_version, campaign_id, campaign_name, channel, short_play_code, optimizer_group_id, optimizer, invest
    过滤条件：WHERE dt <= '${date_var}'

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：user_id, end_time, start_time, sku_id
    过滤条件：WHERE TO_DATE(end_time) >= '${date_var}' AND TO_DATE(start_time) <= '${date_var}'

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：user_id, dt, event_name
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_trade_wide_order_create_info_1d`
    用到字段：user_id, dt, order_create_cnt, order_create_fail_cnt, order_create_cancel_cnt
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `ttt`

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16

**输出指标（聚合）**：
  - `activer_unt` = `BITMAP_UNION(bitmap_keys['activer_unt']) AS activer_unt`
  - `interactive_unt` = `BITMAP_UNION(bitmap_keys['interactive_unt']) AS interactive_unt`
  - `new_user_v3_cnt` = `BITMAP_UNION(bitmap_keys['new_user_v3_cnt']) AS new_user_v3_cnt`
  - `all_subscrible` = `SUM(decimal_keys['all_subscrible']) AS all_subscrible`
  - `subscrible_unt` = `BITMAP_UNION(bitmap_keys['subscrible_unt']) AS subscrible_unt`
  - `member_subscrible_unt` = `BITMAP_UNION(bitmap_keys['member_subscrible_unt']) AS member_subscrible_unt`
  - `member_active_unt` = `BITMAP_UNION(bitmap_keys['member_active_unt']) AS member_active_unt`
  - `member_interactive_unt` = `BITMAP_UNION(bitmap_keys['member_interactive_unt']) AS member_interactive_unt`
  - `new_user_v3_subscrible_unt` = `BITMAP_UNION(bitmap_keys['new_user_v3_subscrible_unt']) AS new_user_v3_subscrible_unt`
  - `renewal_subscrible_unt` = `BITMAP_UNION(bitmap_keys['renewal_subscrible_unt']) AS renewal_subscrible_unt`
  - `expire_subscrible_unt` = `BITMAP_UNION(bitmap_keys['expire_subscrible_unt']) AS expire_subscrible_unt`
  - `subscrible_interactive_d2_unt` = `BITMAP_UNION(bitmap_keys['subscrible_interactive_d2_unt']) AS subscrible_interactive_d2_unt`
  - `subscrible_interactive_d7_unt` = `BITMAP_UNION(bitmap_keys['subscrible_interactive_d7_unt']) AS subscrible_interactive_d7_unt`
  - `subscrible_interactive_d30_unt` = `BITMAP_UNION(bitmap_keys['subscrible_interactive_d30_unt']) AS subscrible_interactive_d30_unt`
  - `subscrible_play_duration` = `SUM(int_keys['subscrible_play_duration']) AS subscrible_play_duration`
  - `subscrible_play_episode_cnt` = `SUM(int_keys['subscrible_play_episode_cnt']) AS subscrible_play_episode_cnt`
  - `subscrible_play_short_play_cnt` = `SUM(int_keys['subscrible_play_short_play_cnt']) AS subscrible_play_short_play_cnt`
  - `subscrible_thing_show_unt` = `BITMAP_UNION(bitmap_keys['subscrible_thing_show_unt']) AS subscrible_thing_show_unt`
  - `not_renewal_subscrible_unt` = `BITMAP_UNION(bitmap_keys['not_renewal_subscrible_unt']) AS not_renewal_subscrible_unt`
  - `interactive_not_subscrible_unt` = `BITMAP_UNION(bitmap_keys['interactive_not_subscrible_unt']) AS interactive_not_subscrible_unt`
  - `order_create_unt` = `BITMAP_UNION(bitmap_keys['order_create_unt']) AS order_create_unt`
  - `order_create_subcrible_unt` = `BITMAP_UNION(bitmap_keys['order_create_subcrible_unt']) AS order_create_subcrible_unt`
  - `order_create_subscrible_fail_unt` = `BITMAP_UNION(bitmap_keys['order_create_subscrible_fail_unt']) AS order_create_subscrible_fail_unt`
  - `order_create_subscrible_cancel_unt` = `BITMAP_UNION(bitmap_keys['order_create_subscrible_cancel_unt']) AS order_create_subscrible_cancel_unt`

**全部来源表**：dim.dim_user_account_view | ads.ads_wide_user_create_v3_1d | dwd.dwd_trade_subscription_user_view | dwm.dwm_user_wide_active_1d | dwm.dwm_trade_wide_order_create_info_1d