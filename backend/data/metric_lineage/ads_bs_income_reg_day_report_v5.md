# ads.ads_bs_income_reg_day_report_v5

## 业务说明

**定义**：每日用户综合收入报表，用于分析各维度下的广告、订单及订阅变现情况。

**使用场景**：商业化和运营团队使用，用于评估不同国家、平台、投放计划的变现效率与ROI，优化预算分配。


### 指标含义

- `all_income` — 总收入，包含广告、订单及订阅的总金额
- `all_pay` — 总内购收入，订单金额与订阅金额之和
- `all_ad_income` — 总广告收入，用户产生的广告变现总金额
- `all_order` — 总订单收入，用户单次购买产生的订单总金额
- `all_subscription` — 总订阅收入，用户订阅产生的总金额
- `all_subscription_net` — 总订阅净收入，扣除渠道分成等成本后的订阅金额
- `order_user_count` — 下单用户数，产生过订单行为的去重用户数
- `subscription_user_count` — 订阅用户数，产生过订阅行为的去重用户数
- `all_income_fix` — 修正后总收入，经过特定业务规则调整后的总收入
- `all_ad_income_fix` — 修正后总广告收入，经过特定业务规则调整后的广告收入


### 过滤条件含义

- `QUALIFY ROW_NUMBER() OVER (PARTITION BY COALESCE(user_id, match_id)` → 去重并获取用户最新的注册基础信息


### 来源表作用

- `ads.ads_wide_user_order_subscrible_ad_v5_1d` — 提供用户每日的订单、订阅及广告收入明细数据
- `ads.ads_wide_user_create_v5_1d` — 提供用户的注册时间、国家、渠道等基础属性维度

---

文件：ads/ads_bs_income_reg_day_report_v5.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_wide_user_order_subscrible_ad_v5_1d`  别名 `a`
    用到字段：dt, country_code, campaign_id_v5, platform, user_id, all_income_amt, ad_amt, order_amt, subscription_amt, subscription_net_amt, all_income_fix_amt, ad_amt_fix, order_net_amt, order_cnt, subscription_cnt
    过滤条件：WHERE a.dt = '${date_var}'

  [LEFT] 内联子查询 `b`
    来源表：ads.ads_wide_user_create_v5_1d
    过滤条件：dt <= '${date_var}' QUALIFY ROW_NUMBER() OVER (PARTITION BY COALESCE(user_id, match_id)

**分组维度**：1 / 2 / 3 / 4 / 5 / 9

**输出指标（聚合）**：
  - `all_income` = `COALESCE(SUM(a.all_income_amt), 0) AS all_income`
  - `all_pay` = `COALESCE(SUM(a.order_amt), 0) + COALESCE(SUM(a.subscription_amt), 0) AS all_pay`
  - `all_ad_income` = `COALESCE(SUM(a.ad_amt), 0) AS all_ad_income`
  - `all_order` = `COALESCE(SUM(a.order_amt), 0) AS all_order`
  - `all_subscription` = `COALESCE(SUM(a.subscription_amt), 0) AS all_subscription`
  - `all_subscription_net` = `COALESCE(SUM(a.subscription_net_amt), 0) AS all_subscription_net`
  - `order_user_count` = `COUNT(DISTINCT CASE WHEN a.order_cnt > 0 THEN a.user_id ELSE NULL END) AS order_user_count`
  - `subscription_user_count` = `COUNT(DISTINCT CASE WHEN a.subscription_cnt > 0 THEN a.user_id ELSE NULL END) AS subscription_user_count`
  - `all_income_fix` = `COALESCE(SUM(a.all_income_fix_amt), 0) AS all_income_fix`
  - `all_ad_income_fix` = `COALESCE(SUM(a.ad_amt_fix), 0) AS all_ad_income_fix`
  - `pay_net_amt` = `COALESCE(SUM(a.order_net_amt), 0) AS pay_net_amt`

**全部来源表**：ads.ads_wide_user_order_subscrible_ad_v5_1d