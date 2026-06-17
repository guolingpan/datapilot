# ads.ads_bi_coupon_active_pay_1d

## 业务说明

**定义**：统计每日应用内优惠券的订单创建与支付转化情况，面向优惠券效果分析场景

**使用场景**：运营团队用于分析各优惠券的拉收效果及支付转化率，从而优化发券策略和提升营收


### 过滤条件含义

- `coupon_id <> '' AND sort = 'inapp'` → 筛选应用内且使用优惠券的订单
- `order_status IN ('2', '5') AND a.coupon_id > 0` → 筛选使用优惠券的有效支付订单
- `event_name IN ('pay_success') AND GET_JSON_OBJECT(event_extra, '$.coupon_id') <> ''` → 筛选使用优惠券的支付成功事件


### 来源表作用

- `dwm.dwm_trade_wide_order_create_info_1d` — 提供订单创建基础数据
- `dwd.dwd_trade_bs_order_view` — 提供业务订单支付状态及金额
- `dwd.dwd_flow_app_event_all_view` — 提供前端支付成功行为埋点
- `dim.dim_user_account_view` — 关联用户账户基础信息
- `dim.dim_mg_sku_product_view` — 关联商品SKU基础信息
- `dim.dim_mg_coupon_view` — 提供优惠券详细属性配置

---

文件：ads/ads_bi_coupon_active_pay_1d.sql
层级：ads

## CTE 血缘

### CTE: order_show

  [MAIN] `dwm.dwm_trade_wide_order_create_info_1d`  别名 `a`
    用到字段：dt, app_language, country_code, platform, scene, coupon_id, product_id, sku, user_id, order_create_cnt, reg_days, sort
    过滤条件：WHERE a.dt = '${date_var}' AND coupon_id <> '' AND sort = 'inapp'

### CTE: temp1

  [MAIN] `dwd.dwd_trade_bs_order_view`  别名 `a`
    用到字段：dt, user_id, country_code, app_language, platform, coupon_id, sku_id, order_no, dollar, order_status
    过滤条件：WHERE a.order_status IN ('2', '5') AND a.dt = '${date_var}' AND a.coupon_id > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dt
    过滤条件：WHERE a.order_status IN ('2', '5') AND a.dt = '${date_var}' AND a.coupon_id > 0

  [MAIN] `dim.dim_mg_sku_product_view`  别名 `c`
    用到字段：gp_sku_id, id
    过滤条件：WHERE a.order_status IN ('2', '5') AND a.dt = '${date_var}' AND a.coupon_id > 0

### CTE: temp2

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, user_id, app_language, country_code, platform, event_extra, event_name
    过滤条件：WHERE event_name IN ('pay_success') AND a.dt = '${date_var}' AND GET_JSON_OBJECT(event_extra, '$.coupon_id') <> ''

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dt, event_name, event_extra
    过滤条件：WHERE event_name IN ('pay_success') AND a.dt = '${date_var}' AND GET_JSON_OBJECT(event_extra, '$.coupon_id') <> ''

### CTE: pay_user

  [MAIN] `temp1`  别名 `a`
    用到字段：dt, app_language, platform, user_type, coupon_id, sku_id, product_id, user_id, amount

  [MAIN] `temp2`  别名 `b`
    用到字段：country_code, scene, user_type, dt, user_id, coupon_id

### CTE: temp

  [MAIN] `order_show`  别名 `a`
    用到字段：country_code, app_language, platform, coupon_id, user_type, scene, sku_id, product_id, order_unt, order_cnt, id, coupon_name, dt

  [MAIN] `pay_user`  别名 `b`
    用到字段：country_code, app_language, platform, coupon_id, user_type, scene, sku_id, product_id, pay_unt, pay_cnt, amount, id, coupon_name, dt

  [MAIN] `dim.dim_mg_coupon_view`
    用到字段：id, coupon_name

## 最终 SELECT 血缘

  [MAIN] `temp`  别名 `a`
    用到字段：*, coupon_id, country_code, app_language, platform, user_type, scene, sku_id, product_id, dt, user_id, order_no, dollar, order_create_cnt, event_extra, amount, order_unt, reg_days, order_cnt, order_status

  [LEFT] `dim.dim_mg_coupon_view`  别名 `b`
    用到字段：coupon_type, id, country_code, scene, user_id, app_language, platform, coupon_id, user_type, sku_id, product_id, pay_unt, dt, pay_cnt, amount
    JOIN ON：a.coupon_id = b.id

**全部来源表**：dwm.dwm_trade_wide_order_create_info_1d | dwd.dwd_trade_bs_order_view | dim.dim_user_account_view | dim.dim_mg_sku_product_view | dwd.dwd_flow_app_event_all_view | temp1 | temp2 | order_show | pay_user | dim.dim_mg_coupon_view | temp