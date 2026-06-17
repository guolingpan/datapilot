# ads.ads_core_metrics

## 业务说明

**定义**：统计每日新增、活跃、行为事件及订阅转化情况的核心指标表。

**使用场景**：管理层与运营团队使用，用于监控大盘核心数据走势，评估获客、活跃及商业化变现效果。


### 指标含义

- `new_users_bit` — 每日新注册用户数（注册时间非空）
- `app_start_users_bit` — 每日启动App的用户数


### 过滤条件含义

- `NOT reg_tm IS NULL` → 筛选出真正完成注册的用户
- `event_name IN ('app_start', 'parse_to_jump', 'order_create_fail', 'order_show', 'order_create', 'interactive', 'app_launch', 'ad_real_impressions', 'ad_placement_show', 'watch_ad_click')` → 筛选启动、订单、广告等核心事件
- `status IN (5)` → 筛选已成功或生效的订阅记录
- `order_status IN (5)` → 筛选已支付或成功的订单记录
- `NOT a.user_id IS NULL` → 剔除无用户归属的异常数据


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供用户基础属性及新增注册数据
- `dwm.dwm_user_wide_active_1d` — 提供每日活跃用户明细
- `dwd.dwd_flow_app_event_all_view` — 提供用户核心行为事件明细
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅状态明细
- `dwd.dwd_trade_bs_order_view` — 提供用户订单交易明细

---

文件：ads/ads_core_metrics.sql
层级：ads

## CTE 血缘

### CTE: user

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：platform, channel, reg_tm, device_id, user_id, match_id, dt
    过滤条件：WHERE dt <= '${date_var}'

### CTE: active

  [MAIN] `user`  别名 `b`
    用到字段：user_id, event_name, dt
    过滤条件：WHERE NOT a.user_id IS NULL

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：user_id, event_name, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: usercnt

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, reg_tm, channel, platform, user_id, match_id
    过滤条件：WHERE dt = '${date_var}' AND NOT reg_tm IS NULL

### CTE: appevent

  [MAIN] `user`  别名 `b`
    用到字段：platform, channel, user_id, event_name, event_extra, app_version, server_time, dt
    过滤条件：WHERE NOT a.user_id IS NULL

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, event_name, event_extra, app_version, server_time, dt
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('app_start', 'parse_to_jump', 'order_create_fail', 'order_show', 'order_create', 'interactive', 'app_launch', 'ad_real_impressions', 'ad_placement_show', 'watch_ad_click')

### CTE: newuserstart

  [MAIN] `usercnt`  别名 `a`
    用到字段：channel, platform, hours, new_users_bit

  [MAIN] `appevent`  别名 `b`
    用到字段：app_start_users_bit, hours, channel, platform

### CTE: sub

  [MAIN] `user`  别名 `b`
    用到字段：platform, channel, user_id, create_time, pay_time, dt, status, order_status
    过滤条件：WHERE NOT a.user_id IS NULL

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：user_id, create_time, dt, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (5)

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：user_id, pay_time, dt, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (5)

### CTE: ord

  [MAIN] `user`  别名 `b`
    用到字段：platform, channel, user_id, dollar, real_dollar, server_time, event_extra, pay_time, create_time, dt, order_status, status, event_name
    过滤条件：WHERE NOT a.user_id IS NULL

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, server_time, event_extra, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'ad_impressions' AND NOT user_id IS NULL

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：user_id, dollar, pay_time, dt, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：user_id, real_dollar, create_time, dt, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 5)

### CTE: newuser

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, reg_tm, channel, platform, user_id, match_id
    过滤条件：WHERE dt = '${date_var}' AND NOT reg_tm IS NULL

### CTE: neword

  [MAIN] `newuser`  别名 `b`
    用到字段：platform, channel, user_id, pay_time, create_time, dt, order_status, status
    过滤条件：WHERE NOT a.user_id IS NULL AND NOT b.user_id IS NULL

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：user_id, pay_time, dt, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：user_id, create_time, dt, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 5)

### CTE: installstart

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：device_id, reg_tm, channel, platform, dt, user_id
    过滤条件：WHERE dt = '${date_var}' AND NOT reg_tm IS NULL AND NOT user_id IS NULL

  [MAIN] `user`  别名 `b`
    用到字段：platform, channel, user_id, device_id, server_time, dt, event_name
    过滤条件：WHERE NOT a.user_id IS NULL

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：user_id, device_id, server_time, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'app_start'

## 最终 SELECT 血缘

  [MAIN] `usercnt`  别名 `a`
    用到字段：dt, hours, channel, platform, natural_users, new_users, match_users, user_id, pay_amt, device_id, event_name, otype, new_users_bit, app_version, event_extra

  [LEFT] `active`  别名 `b`
    用到字段：dau, login_users, platform, channel, user_id, device_id, app_start_users_bit, hours
    JOIN ON：1 = 1

  [LEFT] `appevent`  别名 `c`
    用到字段：match_users_pull_drama_success, pay_fail_users, start_pay_users, daily_active_users, ads_scene_show_count, ads_scene_count, incentive_ads_show_count, incentive_ads_scene_count, hours, channel, platform
    JOIN ON：a.channel = c.channel AND a.platform = c.platform AND a.hours = c.hours

  [LEFT] `sub`  别名 `d`
    用到字段：unsubscribe_count, hours, channel, platform
    JOIN ON：a.channel = d.channel AND a.platform = d.platform AND a.hours = d.hours

  [LEFT] `ord`  别名 `e`
    用到字段：order_total, total_income, hours, channel, platform
    JOIN ON：a.channel = e.channel AND a.platform = e.platform AND a.hours = e.hours

  [LEFT] `neword`  别名 `f`
    用到字段：new_internal_purchase_users, new_subscription_users, hours, channel, platform
    JOIN ON：a.channel = f.channel AND a.platform = f.platform AND a.hours = f.hours

  [LEFT] `newuserstart`  别名 `g`
    用到字段：app_start_users, hours, channel, platform
    JOIN ON：a.channel = g.channel AND a.platform = g.platform AND a.hours = g.hours

  [LEFT] `installstart`  别名 `h`
    用到字段：app_start_devices, new_install_users, hours, channel, platform
    JOIN ON：a.channel = h.channel AND a.platform = h.platform AND a.hours = h.hours

**全部来源表**：ads.ads_wide_user_create_v3_1d | user | dwm.dwm_user_wide_active_1d | dwd.dwd_flow_app_event_all_view | usercnt | appevent | dwd.dwd_trade_subscription_user_view | dwd.dwd_trade_bs_order_view | newuser | active | sub | ord | neword | newuserstart | installstart