# ads.ads_bs_natural_user_short_play_stats_v3_bak

## 业务说明

**定义**：按国家、平台和短剧统计自然用户的营收、转化及退款情况的备份报表。

**使用场景**：短剧运营和产品团队使用，用于评估自然流量下各短剧的吸金能力、新用户转化率及订阅退款情况，指导内容运营策略。


### 指标含义

- `SUM(all_income)` — 自然用户的总收入（含充值与广告等）
- `SUM(all_pay)` — 自然用户的总充值金额
- `SUM(all_ad_income)` — 自然用户产生的总广告收入
- `SUM(new_user_income)` — 新增自然用户产生的总收入
- `SUM(new_user_pay)` — 新增自然用户产生的充值金额
- `SUM(new_ad_income)` — 新增自然用户产生的广告收入
- `SUM(new_user_count)` — 新增自然用户总人数
- `SUM(new_user_pay_count)` — 新增自然用户中发生付费的人数
- `SUM(pay_user_count)` — 产生付费行为的自然用户总数
- `SUM(all_order)` — 自然用户产生的总订单笔数
- `SUM(all_subscription)` — 自然用户产生的总订阅量
- `SUM(new_user_order)` — 新增自然用户产生的总订单笔数
- `SUM(new_user_subscription)` — 新增自然用户产生的总订阅量
- `SUM(order_user_count)` — 产生订单行为的自然用户总数
- `SUM(subscription_user_count)` — 产生订阅行为的自然用户总数
- `SUM(new_user_order_count)` — 产生订单行为的新增自然用户数
- `SUM(new_user_subscription_count)` — 产生订阅行为的新增自然用户数
- `SUM(all_income_fix)` — 修正后的总收入（通常剔除退款或异常）
- `SUM(all_ad_income_fix)` — 修正后的总广告收入
- `SUM(new_user_income_fix)` — 修正后的新用户总收入
- `SUM(new_ad_income_fix)` — 修正后的新用户广告收入
- `SUM(subscription_refund_count)` — 订阅退款的总笔数
- `SUM(new_user_subscription_refund_count)` — 新增自然用户的订阅退款总笔数


### 来源表作用

- `t5` — 提供短剧自然用户基础明细或轻度汇总数据

---

文件：ads/ads_bs_natural_user_short_play_stats_v3_bak.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t5`

**分组维度**：dt / country_code / short_play_id / platform

**输出指标（聚合）**：
  - `SUM(all_income)` = `SUM(all_income)`
  - `SUM(all_pay)` = `SUM(all_pay)`
  - `SUM(all_ad_income)` = `SUM(all_ad_income)`
  - `SUM(new_user_income)` = `SUM(new_user_income)`
  - `SUM(new_user_pay)` = `SUM(new_user_pay)`
  - `SUM(new_ad_income)` = `SUM(new_ad_income)`
  - `SUM(new_user_count)` = `SUM(new_user_count)`
  - `SUM(new_user_pay_count)` = `SUM(new_user_pay_count)`
  - `SUM(pay_user_count)` = `SUM(pay_user_count)`
  - `SUM(all_order)` = `SUM(all_order)`
  - `SUM(all_subscription)` = `SUM(all_subscription)`
  - `SUM(new_user_order)` = `SUM(new_user_order)`
  - `SUM(new_user_subscription)` = `SUM(new_user_subscription)`
  - `SUM(order_user_count)` = `SUM(order_user_count)`
  - `SUM(subscription_user_count)` = `SUM(subscription_user_count)`
  - `SUM(new_user_order_count)` = `SUM(new_user_order_count)`
  - `SUM(new_user_subscription_count)` = `SUM(new_user_subscription_count)`
  - `SUM(all_income_fix)` = `SUM(all_income_fix)`
  - `SUM(all_ad_income_fix)` = `SUM(all_ad_income_fix)`
  - `SUM(new_user_income_fix)` = `SUM(new_user_income_fix)`
  - `SUM(new_ad_income_fix)` = `SUM(new_ad_income_fix)`
  - `SUM(subscription_refund_count)` = `SUM(subscription_refund_count)`
  - `SUM(new_user_subscription_refund_count)` = `SUM(new_user_subscription_refund_count)`

**全部来源表**：