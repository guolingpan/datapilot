# ads.ads_bi_coupon_sku_subscribe_info_ed

## 业务说明

**定义**：统计使用优惠券的订阅产品支付用户数与金额，用于评估优惠券转化效果。

**使用场景**：运营和产品团队使用，用于分析各优惠券及SKU的订阅转化效果，评估促销活动ROI，优化发券策略。


### 指标含义

- `pay_unt` — 使用优惠券的去重支付用户数
- `pay_amt` — 使用优惠券的支付总金额


### 过滤条件含义

- `a.status IN (1, 2, 5)` → 限定订阅状态为成功或有效状态
- `a.coupon_id > 0` → 限定必须是使用了优惠券的订单


### 来源表作用

- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅交易明细及支付金额
- `dim.dim_sub_product_info_view` — 提供订阅SKU及产品基础信息
- `dim.dim_mg_coupon_view` — 提供优惠券名称等基础信息

---

文件：ads/ads_bi_coupon_sku_subscribe_info_ed.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：dt, user_id, order_no, first_subscription, first_subscription_order_no, real_dollar, coupon_id, country_code, app_language, platform, app_version, sku_id, product_id, status
    过滤条件：WHERE dt <= '${date_var}' AND a.status IN (1, 2, 5) AND a.coupon_id > 0

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b`
    用到字段：app_version, sku_id, subscription_id, name, product_id, dt
    过滤条件：WHERE dt <= '${date_var}' AND a.status IN (1, 2, 5) AND a.coupon_id > 0

  [MAIN] `dim.dim_mg_coupon_view`  别名 `d`
    用到字段：coupon_name, app_version, id, dt
    过滤条件：WHERE dt <= '${date_var}' AND a.status IN (1, 2, 5) AND a.coupon_id > 0

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：pay, dwd.dwd_trade_subscr

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11

**输出指标（聚合）**：
  - `pay_unt` = `BITMAP_AGG(user_id) AS pay_unt`
  - `pay_amt` = `SUM(pay_amt) AS pay_amt`

**全部来源表**：dwd.dwd_trade_subscription_user_view | dim.dim_sub_product_info_view | dim.dim_mg_coupon_view