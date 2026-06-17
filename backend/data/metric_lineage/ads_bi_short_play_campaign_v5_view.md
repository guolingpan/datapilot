# ads.ads_bi_short_play_campaign_v5_view

## 业务说明

**定义**：统计短剧广告计划维度的投放消耗与回收数据，用于买量ROI分析。

**使用场景**：优化师和业务负责人使用。用于监控广告计划的获客成本、规模及充值回收情况，指导预算分配与计划调整决策。


### 指标含义

- `update_time` — 数据最新更新时间
- `spend` — 广告总消耗金额
- `spend_net` — 广告净消耗金额（剔除赠款等）
- `impressions` — 广告总曝光展现次数
- `clicks` — 广告总点击次数
- `new_user_count` — 广告带来的新增用户数
- `pay_user_count` — 产生付费行为的用户总数
- `new_user_income` — 新增用户带来的总收入金额
- `new_user_income_fix` — 修正后的新增用户收入金额
- `all_pay` — 所有用户的总充值付费金额


### 来源表作用

- `ads.ads_bs_day_report_v5` — 提供每日广告投放与回收基础明细数据

---

文件：ads/ads_bi_short_play_campaign_v5_view.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_bs_day_report_v5`  别名 `report`
    用到字段：dt, campaign_id, update_time, spend, spend_net, impressions, clicks, new_user_count, pay_user_count, new_user_income, new_user_income_fix, all_pay, all_ad_income, all_ad_income_fix, new_user_pay_count, new_user_order_count, new_user_pay, new_ad_income, new_ad_income_fix, pv, button_clicks, all_income, all_income_fix, all_order, all_subscription, all_subscription_net, new_user_subscription, new_user_subscription_net, new_user_order, subscription_user_count, new_user_subscription_count, subscription_refund_count, new_user_subscription_refund_count, pay_net_amt, new_user_pay_net_amt

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `update_time` = `MAX("ads"."report"."update_time") AS "update_time"`
  - `spend` = `SUM("ads"."report"."spend") AS "spend"`
  - `spend_net` = `SUM("ads"."report"."spend_net") AS "spend_net"`
  - `impressions` = `SUM("ads"."report"."impressions") AS "impressions"`
  - `clicks` = `SUM("ads"."report"."clicks") AS "clicks"`
  - `new_user_count` = `SUM("ads"."report"."new_user_count") AS "new_user_count"`
  - `pay_user_count` = `SUM("ads"."report"."pay_user_count") AS "pay_user_count"`
  - `new_user_income` = `SUM("ads"."report"."new_user_income") AS "new_user_income"`
  - `new_user_income_fix` = `SUM("ads"."report"."new_user_income_fix") AS "new_user_income_fix"`
  - `all_pay` = `SUM("ads"."report"."all_pay") AS "all_pay"`
  - `all_ad_income` = `SUM("ads"."report"."all_ad_income") AS "all_ad_income"`
  - `all_ad_income_fix` = `SUM("ads"."report"."all_ad_income_fix") AS "all_ad_income_fix"`
  - `new_user_pay_count` = `SUM("ads"."report"."new_user_pay_count") AS "new_user_pay_count"`
  - `new_user_order_count` = `SUM("ads"."report"."new_user_order_count") AS "new_user_order_count"`
  - `new_user_pay` = `SUM("ads"."report"."new_user_pay") AS "new_user_pay"`
  - `new_ad_income` = `SUM("ads"."report"."new_ad_income") AS "new_ad_income"`
  - `new_ad_income_fix` = `SUM("ads"."report"."new_ad_income_fix") AS "new_ad_income_fix"`
  - `pv` = `SUM("ads"."report"."pv") AS "pv"`
  - `button_clicks` = `SUM("ads"."report"."button_clicks") AS "button_clicks"`
  - `all_income` = `SUM("ads"."report"."all_income") AS "all_income"`
  - `all_income_fix` = `SUM("ads"."report"."all_income_fix") AS "all_income_fix"`
  - `all_order` = `SUM("ads"."report"."all_order") AS "all_order"`
  - `all_subscription` = `SUM("ads"."report"."all_subscription") AS "all_subscription"`
  - `all_subscription_net` = `SUM("ads"."report"."all_subscription_net") AS "all_subscription_net"`
  - `new_user_subscription` = `SUM("ads"."report"."new_user_subscription") AS "new_user_subscription"`
  - `new_user_subscription_net` = `SUM("ads"."report"."new_user_subscription_net") AS "new_user_subscription_net"`
  - `new_user_order` = `SUM("ads"."report"."new_user_order") AS "new_user_order"`
  - `subscription_user_count` = `SUM("ads"."report"."subscription_user_count") AS "subscription_user_count"`
  - `new_user_subscription_count` = `SUM("ads"."report"."new_user_subscription_count") AS "new_user_subscription_count"`
  - `subscription_refund_count` = `SUM("ads"."report"."subscription_refund_count") AS "subscription_refund_count"`
  - `new_user_subscription_refund_count` = `SUM("ads"."report"."new_user_subscription_refund_count") AS "new_user_subscription_refund_count"`
  - `pay_net_amt` = `SUM("ads"."report"."pay_net_amt") AS "pay_net_amt"`
  - `new_user_pay_net_amt` = `SUM("ads"."report"."new_user_pay_net_amt") AS "new_user_pay_net_amt"`

**全部来源表**：ads.ads_bs_day_report_v5