# ads.ads_bi_activity_sku_subscribe_info

## 业务说明

**定义**：统计各活动下订阅SKU的支付人数与金额，用于分析活动转化效果。

**使用场景**：运营团队使用。通过分析各活动带来的订阅用户数和收入，评估活动ROI，优化后续营销策略与资源投放。


### 指标含义

- `pay_unt` — 参与活动并成功支付订阅的去重用户数
- `pay_amt` — 参与活动并成功支付订阅的总金额


### 过滤条件含义

- `status IN (1, 2, 5)` → 筛选处于有效状态的订阅记录
- `NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> '' AND sku LIKE '%sub%'` → 筛选参与活动且购买订阅商品的记录


### 来源表作用

- `dim.dim_sub_product_info_view` — 提供订阅产品的名称、SKU等基础属性信息
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅状态、首订等明细数据
- `dwm.dwm_trade_user_pay_success_1d` — 提供用户支付成功明细及关联的活动信息

---

文件：ads/ads_bi_activity_sku_subscribe_info.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b2`
    用到字段：sku_id, subscription_id, name, product_id, dt, order_no, user_id, first_subscription_order_no, first_subscription, country_code, app_language, platform, activity_id, activity_name, real_dollar, rn, status, sku, lst_tm

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, order_no, user_id, product_id, first_subscription_order_no, first_subscription, real_dollar, status
    过滤条件：WHERE dt <= '${date_var}' AND status IN (1, 2, 5)

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`
    用到字段：dt, order_no, country_code, app_language, platform, activity_id, activity_name, sku, lst_tm
    过滤条件：WHERE dt <= '${date_var}' AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> '' AND sku LIKE '%sub%'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：pay, dwd.dwd_trade_subscription_user_view
    过滤条件：dt <= '${date_var}' AND status IN (1, 2, 5)) AS p1 ON f1.

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11

**输出指标（聚合）**：
  - `pay_unt` = `BITMAP_AGG(user_id) AS pay_unt`
  - `pay_amt` = `SUM(pay_amt) AS pay_amt`

**全部来源表**：dim.dim_sub_product_info_view | dwd.dwd_trade_subscription_user_view | dwm.dwm_trade_user_pay_success_1d