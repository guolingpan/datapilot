# ads.ads_bi_coupon_id_pay_1d

## 业务说明

**定义**：统计各优惠券每日曝光、点击、下单及支付转化，评估发券效果。

**使用场景**：运营和营销人员使用。通过分析优惠券核销率和带来的实际收入，优化发券策略与预算分配。


### 指标含义

- `show_cnt` — 优惠券活动入口的曝光次数
- `click_cnt` — 优惠券活动入口的点击次数
- `order_cnt` — 领券后的订单曝光（下单）次数
- `pay_user_cnt` — 使用优惠券并成功支付的订阅人数
- `pay_amount` — 使用优惠券支付的实际金额（美元）


### 过滤条件含义

- `event_name IN ('bf_act_entry_show_all', 'bf_act_entry_click_all')` → 筛选优惠券活动的曝光与点击事件
- `GET_JSON_OBJECT(event_extra, '$.coupon_id') <> ''` → 确保事件中包含有效的优惠券ID
- `event_name = 'order_show'` → 筛选订单曝光（即下单）事件
- `a.is_test = '2'` → 排除测试订单，仅保留真实用户
- `a.status IN ('1', '2', '5')` → 筛选支付成功或生效中的订阅订单
- `a.coupon_id > 0` → 筛选实际使用了优惠券的订单


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App内曝光、点击及下单行为数据
- `dim.dim_user_account_view` — 提供用户账户基础信息用于关联
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅支付明细及实际支付金额
- `dim.dim_mg_coupon_view` — 提供优惠券的维度属性信息

---

文件：ads/ads_bi_coupon_id_pay_1d.sql
层级：ads

## CTE 血缘

### CTE: coupon_show

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, country_code, app_language, platform, event_extra, user_id, event_name
    过滤条件：WHERE event_name IN ('bf_act_entry_show_all', 'bf_act_entry_click_all') AND a.dt = '${date_var}' AND GET_JSON_OBJECT(event_extra, '$.coupon_id') <> ''

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：event_extra, user_id, dt, event_name
    过滤条件：WHERE event_name IN ('bf_act_entry_show_all', 'bf_act_entry_click_all') AND a.dt = '${date_var}' AND GET_JSON_OBJECT(event_extra, '$.coupon_id') <> ''

### CTE: order_create

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, country_code, app_language, platform, event_extra, user_id, event_name
    过滤条件：WHERE event_name = 'order_show' AND a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：event_extra, user_id, dt, event_name
    过滤条件：WHERE event_name = 'order_show' AND a.dt = '${date_var}'

### CTE: pay_user

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：dt, country_code, app_language, platform, coupon_id, user_id, real_dollar, create_time, is_test, status
    过滤条件：WHERE a.is_test = '2' AND a.status IN ('1', '2', '5') AND CAST(a.create_time AS DATE) >= '${date_var}' AND CAST(a.create_time AS DATE) <= '${date_var}' AND a.coupon_id > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：real_dollar, user_id, dt
    过滤条件：WHERE a.is_test = '2' AND a.status IN ('1', '2', '5') AND CAST(a.create_time AS DATE) >= '${date_var}' AND CAST(a.create_time AS DATE) <= '${date_var}' AND a.coupon_id > 0

### CTE: temp

  [MAIN] `coupon_show`  别名 `a`
    用到字段：country_code, app_language, platform, coupon_id, user_type, show_uv, show_pv, click_uv, click_pv, id, coupon_name, dt

  [MAIN] `order_create`  别名 `b`
    用到字段：country_code, app_language, platform, coupon_id, user_type, order_uv, order_cnt, id, coupon_name, dt

  [MAIN] `pay_user`  别名 `c`
    用到字段：country_code, app_language, platform, coupon_id, user_type, pay_unt, pay_cnt, amount, id, coupon_name, dt

  [MAIN] `dim.dim_mg_coupon_view`
    用到字段：id, coupon_name

## 最终 SELECT 血缘

  [MAIN] `temp`  别名 `a`
    用到字段：*, coupon_id, country_code, app_language, platform, user_type, dt, user_id, show_uv, show_pv, click_uv, click_pv, create_time, is_test, status

  [LEFT] `dim.dim_mg_coupon_view`  别名 `b`
    用到字段：coupon_type, id, user_id, country_code, app_language, platform, coupon_id, user_type, order_uv, order_cnt, dt
    JOIN ON：a.coupon_id = b.id

**全部来源表**：dwd.dwd_flow_app_event_all_view | dim.dim_user_account_view | dwd.dwd_trade_subscription_user_view | coupon_show | order_create | pay_user | dim.dim_mg_coupon_view | temp