# dwd.dwd_payment_data_1d

## 业务说明

**定义**：每日按广告活动和国家统计的支付、订单与订阅明细数据。

**使用场景**：市场投放与商业化团队用于评估各广告活动在不同国家的ROI、新客转化及整体营收表现。


### 指标含义

- `SUM(all_pay)` — 每日总支付金额或次数汇总
- `SUM(all_order)` — 每日总订单金额或次数汇总
- `SUM(all_subscription)` — 每日总订阅金额或次数汇总
- `SUM(new_user_pay)` — 每日新用户产生的总支付金额或次数
- `SUM(new_user_order)` — 每日新用户产生的总订单金额或次数
- `SUM(new_user_subscription)` — 每日新用户产生的总订阅金额或次数
- `SUM(pay_user_count)` — 每日发生支付行为的去重用户总数
- `SUM(order_user_count)` — 每日发生下单行为的去重用户总数
- `SUM(subscription_user_count)` — 每日发生订阅行为的去重用户总数
- `SUM(new_user_pay_count)` — 每日发生支付行为的新用户总数
- `SUM(new_user_order_count)` — 每日发生下单行为的新用户总数
- `SUM(new_user_subscription_count)` — 每日发生订阅行为的新用户总数
- `SUM(all_subscription_net)` — 每日总净订阅金额（通常扣除退款）
- `SUM(new_user_subscription_net)` — 每日新用户净订阅金额（通常扣除退款）

---

文件：dwd/dwd_payment_data_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t7`

**分组维度**：campaign_id / dt / country_code

**输出指标（聚合）**：
  - `SUM(all_pay)` = `SUM(all_pay)`
  - `SUM(all_order)` = `SUM(all_order)`
  - `SUM(all_subscription)` = `SUM(all_subscription)`
  - `SUM(new_user_pay)` = `SUM(new_user_pay)`
  - `SUM(new_user_order)` = `SUM(new_user_order)`
  - `SUM(new_user_subscription)` = `SUM(new_user_subscription)`
  - `SUM(pay_user_count)` = `SUM(pay_user_count)`
  - `SUM(order_user_count)` = `SUM(order_user_count)`
  - `SUM(subscription_user_count)` = `SUM(subscription_user_count)`
  - `SUM(new_user_pay_count)` = `SUM(new_user_pay_count)`
  - `SUM(new_user_order_count)` = `SUM(new_user_order_count)`
  - `SUM(new_user_subscription_count)` = `SUM(new_user_subscription_count)`
  - `SUM(all_subscription_net)` = `SUM(all_subscription_net)`
  - `SUM(new_user_subscription_net)` = `SUM(new_user_subscription_net)`

**全部来源表**：