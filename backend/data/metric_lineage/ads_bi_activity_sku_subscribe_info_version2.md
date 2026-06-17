# ads.ads_bi_activity_sku_subscribe_info_version2

## 业务说明

**定义**：统计各活动及SKU的订阅支付用户数与金额，用于活动转化分析。

**使用场景**：运营和产品团队使用，用于评估不同活动及SKU的订阅转化效果与营收贡献，以优化活动策略。


### 指标含义

- `pay_unt` — 活动订阅的去重支付用户数
- `pay_amt` — 活动订阅的支付总金额


### 过滤条件含义

- `WHERE dt <= '${date_var}' AND type = 2` → 筛选特定交易类型（推测为订阅）的记录


### 来源表作用

- `dws.dws_trade_user_first_activity_1d` — 提供用户首次参与活动的交易汇总数据
- `dwd.dwd_trade_subscription_user_v` — 提供用户订阅状态及明细属性信息

---

文件：ads/ads_bi_activity_sku_subscribe_info_version2.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dws.dws_trade_user_first_activity_1d`
    用到字段：dt, user_id, order_no, first_subscription, first_subscription_order_no, pay_amt, activity_id, activity_name, country_code, app_language, platform, app_version, sku_id, product_id, product_name, type
    过滤条件：WHERE dt <= '${date_var}' AND type = 2

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：pay, dwd.dwd_trade_subscription_user_v

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13

**输出指标（聚合）**：
  - `pay_unt` = `BITMAP_AGG(user_id) AS pay_unt`
  - `pay_amt` = `SUM(pay_amt) AS pay_amt`

**全部来源表**：dws.dws_trade_user_first_activity_1d