# ads.ads_bs_platform_day_report_v3

## 业务说明

**定义**：每日各国家和平台的营收、订单、广告收入及活跃用户汇总报表。

**使用场景**：运营和管理层使用，用于监控各国家和平台的每日营收、广告变现及用户转化情况，辅助资源分配决策。


### 指标含义

- `all_pay` — 总支付金额，基于底层数据求和
- `all_order` — 总订单量，基于底层数据求和
- `all_subscription` — 总订阅量或金额，基于底层数据求和
- `new_user_pay` — 新用户产生的支付总金额
- `new_user_order` — 新用户产生的总订单量
- `new_user_subscription` — 新用户产生的总订阅量或金额
- `pay_user_count` — 发生支付行为的总用户数
- `order_user_count` — 发生下单行为的总用户数
- `subscription_user_count` — 发生订阅行为的总用户数
- `new_user_pay_count` — 发生支付行为的新用户数
- `new_user_order_count` — 发生下单行为的新用户数
- `new_user_subscription_count` — 发生订阅行为的新用户数
- `all_ad_income` — 总广告收入，基于底层数据求和
- `new_ad_income` — 新用户产生的广告收入
- `all_ad_income_fix` — 修正或调整后的总广告收入
- `new_ad_income_fix` — 修正或调整后的新用户广告收入
- `active_user_count` — 当日活跃用户总数


### 来源表作用

- `ads.ads_bs_day_report_v3` — 提供基础营收、广告及用户活跃汇总数据

---

文件：ads/ads_bs_platform_day_report_v3_bak.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_bs_day_report_v3`
    过滤条件：WHERE dt = '${date_var}'

**分组维度**：country_code / platform

**输出指标（聚合）**：
  - `all_pay` = `SUM(all_pay) AS all_pay /* 9.1 计算支付数据，使用hi_day_report_v3数据求和，查询ck */`
  - `all_order` = `SUM(all_order) AS all_order`
  - `all_subscription` = `SUM(all_subscription) AS all_subscription`
  - `new_user_pay` = `SUM(new_user_pay) AS new_user_pay`
  - `new_user_order` = `SUM(new_user_order) AS new_user_order`
  - `new_user_subscription` = `SUM(new_user_subscription) AS new_user_subscription`
  - `pay_user_count` = `SUM(pay_user_count) AS pay_user_count`
  - `order_user_count` = `SUM(order_user_count) AS order_user_count`
  - `subscription_user_count` = `SUM(subscription_user_count) AS subscription_user_count`
  - `new_user_pay_count` = `SUM(new_user_pay_count) AS new_user_pay_count`
  - `new_user_order_count` = `SUM(new_user_order_count) AS new_user_order_count`
  - `new_user_subscription_count` = `SUM(new_user_subscription_count) AS new_user_subscription_count`
  - `all_ad_income` = `SUM(all_ad_income) AS all_ad_income /* 9.2 计算广告收入，使用hi_day_report_v3数据求和，查询ck */`
  - `new_ad_income` = `SUM(new_ad_income) AS new_ad_income`
  - `all_ad_income_fix` = `SUM(all_ad_income_fix) AS all_ad_income_fix`
  - `new_ad_income_fix` = `SUM(new_ad_income_fix) AS new_ad_income_fix`
  - `active_user_count` = `SUM(active_user_count) AS active_user_count /* 9.3 计算活跃用户数，使用hi_day_report_v3数据求和，查询ck */`
  - `new_user_count` = `SUM(new_user_count) AS new_user_count /* 9.4 计算新增用户数，使用hi_day_report_v3数据求和，查询ck */`
  - `pv` = `SUM(pv) AS pv /* 9.5 计算广告点击数据，使用hi_day_report_v3数据求和，查询ck */`
  - `button_clicks` = `SUM(button_clicks) AS button_clicks`
  - `spend` = `SUM(spend) AS spend /* 9.6 计算消耗数据，使用hi_day_report_v3数据求和，查询ck */`
  - `clicks` = `SUM(clicks) AS clicks`
  - `gross_impressions` = `SUM(gross_impressions) AS gross_impressions`
  - `impressions` = `SUM(impressions) AS impressions`
  - `update_time` = `MAX(cost_update_time) AS update_time`
  - `all_income` = `COALESCE(SUM(all_pay), 0) /* 其他字段 */ + COALESCE(SUM(all_ad_income), 0) AS all_income`
  - `new_user_income` = `SUM(new_user_income) AS new_user_income`
  - `all_income_fix` = `COALESCE(SUM(all_pay), 0) + COALESCE(SUM(all_ad_income_fix), 0) AS all_income_fix`
  - `new_user_income_fix` = `SUM(new_user_income_fix) AS new_user_income_fix`

**全部来源表**：ads.ads_bs_day_report_v3