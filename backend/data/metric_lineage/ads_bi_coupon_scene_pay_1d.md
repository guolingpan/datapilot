# ads.ads_bi_coupon_scene_pay_1d

## 业务说明

**定义**：每日各场景下使用优惠券的订阅订单创建与支付转化统计表。

**使用场景**：运营和商业化团队使用，用于评估不同场景下优惠券对订阅支付的转化效果，优化发券策略。


### 指标含义

- `order_create_cnt` — 使用优惠券的订阅订单创建总数
- `real_dollar` — 实际支付的金额（美元）
- `pay_amt` — 支付成功的总金额


### 过滤条件含义

- `coupon_id <> '' AND sort = 'subscribe'` → 仅统计使用了优惠券的订阅类订单
- `a.is_test = '2' AND a.status IN ('1', '2', '5') AND a.coupon_id > 0` → 筛选真实用户的有效用券支付记录
- `coupon_id <> ''` → 仅统计使用了优惠券的支付记录


### 来源表作用

- `dwm.dwm_trade_wide_order_create_info_1d` — 提供每日用券订单创建基础数据
- `dwd.dwd_trade_subscription_user_view` — 提供订阅用户的实际支付明细
- `dim.dim_user_account_view` — 提供用户账户基础维度信息
- `dwm.dwm_trade_user_pay_success_1d` — 提供每日支付成功的汇总数据
- `dim.dim_mg_coupon_view` — 提供优惠券的详细属性维度
- `dim.dim_sub_product_info_view` — 提供订阅产品的详细属性维度

---

文件：ads/ads_bi_coupon_scene_pay_1d.sql
层级：ads

## CTE 血缘

### CTE: order_show

  [MAIN] `dwm.dwm_trade_wide_order_create_info_1d`  别名 `a`
    用到字段：dt, app_language, country_code, platform, scene, coupon_id, product_id, sku, user_id, order_create_cnt, reg_days, sort
    过滤条件：WHERE a.dt = '${date_var}' AND coupon_id <> '' AND sort = 'subscribe'

### CTE: temp1

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：dt, user_id, country_code, app_language, platform, coupon_id, product_id, order_no, real_dollar, create_time, is_test, status
    过滤条件：WHERE a.is_test = '2' AND a.status IN ('1', '2', '5') AND CAST(a.create_time AS DATE) >= '${date_var}' AND CAST(a.create_time AS DATE) <= '${date_var}' AND a.coupon_id > 0

  [MAIN] `dim.dim_user_account_view`  别名 `c`
    用到字段：order_no, user_id, dt
    过滤条件：WHERE a.is_test = '2' AND a.status IN ('1', '2', '5') AND CAST(a.create_time AS DATE) >= '${date_var}' AND CAST(a.create_time AS DATE) <= '${date_var}' AND a.coupon_id > 0

### CTE: temp2

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`  别名 `a`
    用到字段：dt, user_id, app_language, country_code, platform, scene, coupon_id, order_no, pay_amt, reg_days
    过滤条件：WHERE a.dt = '${date_var}' AND coupon_id <> ''

### CTE: pay_user

  [MAIN] `temp1`  别名 `a`
    用到字段：dt, country_code, app_language, platform, user_type, coupon_id, product_id, user_id, amount

  [MAIN] `temp2`  别名 `b`
    用到字段：scene, user_type, dt, user_id, coupon_id

### CTE: temp

  [MAIN] `order_show`  别名 `a`
    用到字段：country_code, app_language, platform, coupon_id, scene, user_type, order_unt, order_cnt, id, coupon_name, subscription_id, product_id, sku_id, dt

  [MAIN] `pay_user`  别名 `b`
    用到字段：country_code, app_language, platform, coupon_id, scene, user_type, pay_unt, pay_cnt, amount, id, coupon_name, subscription_id, product_id, sku_id, dt

  [MAIN] `dim.dim_mg_coupon_view`
    用到字段：id, coupon_name

  [MAIN] `dim.dim_sub_product_info_view`
    用到字段：subscription_id, product_id, sku_id

## 最终 SELECT 血缘

  [MAIN] `temp`  别名 `a`
    用到字段：*, coupon_id, country_code, app_language, platform, scene, sku_id, product_id, user_type, dt, user_id, real_dollar, amount, order_unt, order_cnt, reg_days, create_time, is_test, status

  [LEFT] `dim.dim_mg_coupon_view`  别名 `b`
    用到字段：coupon_type, id, scene, country_code, app_language, platform, coupon_id, user_type, pay_unt, pay_cnt, amount, product_id, dt, user_id
    JOIN ON：a.coupon_id = b.id

**全部来源表**：dwm.dwm_trade_wide_order_create_info_1d | dwd.dwd_trade_subscription_user_view | dim.dim_user_account_view | dwm.dwm_trade_user_pay_success_1d | temp1 | temp2 | order_show | pay_user | dim.dim_mg_coupon_view | dim.dim_sub_product_info_view | temp