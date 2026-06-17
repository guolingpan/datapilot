# ads.ads_bi_activity_sku_subscribe_info_version2_ed

## 业务说明

**定义**：统计各活动SKU的订阅支付用户数与金额，用于分析活动转化效果。

**使用场景**：运营和产品团队使用，用于评估不同活动、SKU的订阅转化表现，优化活动策略和商品定价。


### 指标含义

- `pay_unt` — 活动订阅支付的去重用户数
- `pay_amt` — 活动订阅支付的总金额


### 过滤条件含义

- `WHERE dt <= '${date_var}' AND type = 2` → 筛选指定日期前且交易类型为特定活动的数据


### 来源表作用

- `dws.dws_trade_user_first_activity_1d` — 提供用户首次参与活动的交易汇总指标
- `dwd.dwd_trade_su` — 提供订阅订单的详细属性维度信息

---

文件：ads/ads_bi_activity_sku_subscribe_info_version2_ed.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dws.dws_trade_user_first_activity_1d`
    用到字段：dt, user_id, order_no, first_subscription, first_subscription_order_no, pay_amt, activity_id, activity_name, country_code, app_language, platform, app_version, sku_id, product_id, product_name, type
    过滤条件：WHERE dt <= '${date_var}' AND type = 2

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：pay, dwd.dwd_trade_su

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11

**输出指标（聚合）**：
  - `pay_unt` = `BITMAP_AGG(user_id) AS pay_unt`
  - `pay_amt` = `SUM(pay_amt) AS pay_amt`

**全部来源表**：dws.dws_trade_user_first_activity_1d