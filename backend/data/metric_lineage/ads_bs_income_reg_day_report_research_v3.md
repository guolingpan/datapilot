# ads.ads_bs_income_reg_day_report_research_v3

## 业务说明

**定义**：按注册日、国家、渠道等多维度拆解的用户每日收入报表，用于LTV分析。

**使用场景**：投放优化师和商业化分析师使用，用于追踪不同买量渠道和国家的新增用户在后续各天的变现能力及回本情况。


### 指标含义

- `all_income` — 用户产生的总收入（含广告、内购、订阅等）
- `all_pay` — 用户付费总收入（内购收入加订阅收入）
- `all_ad_income` — 用户产生的广告总收入
- `all_order` — 用户产生的内购（单次购买）总收入
- `all_subscription` — 用户产生的订阅总收入
- `all_subscription_net` — 扣除分成或退款后的订阅净收入
- `order_user_count` — 发生内购行为的去重用户人数
- `subscription_user_count` — 发生订阅行为的去重用户人数
- `all_income_fix` — 修正后的总收入（可能处理了汇率或延迟归因）
- `all_ad_income_fix` — 修正后的广告总收入


### 过滤条件含义

- `dt <= '${date_var}' QUALIFY ROW_NUMBER() OVER (PARTITION BY COALESCE(user_id, match_id)` → 获取统计日期及之前的用户唯一注册信息


### 来源表作用

- `ads.ads_wide_user_order_subscrible_ad_research_1d` — 提供用户每日内购、订阅、广告收入及行为明细
- `ads.ads_wide_user_create_v3_1d` — 提供用户注册日期、国家、渠道等基础属性维度

---

文件：ads/ads_bs_income_reg_day_report_research_v3.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_wide_user_order_subscrible_ad_research_1d`  别名 `a`
    用到字段：dt, country_code, campaign_id, platform, user_id, all_income_amt, ad_amt, order_amt, subscription_amt, subscription_net_amt, all_income_fix_amt, ad_amt_fix, order_net_amt, is_order_user, is_subscription_user
    过滤条件：WHERE a.dt = '${date_var}'

  [LEFT] 内联子查询 `b`
    来源表：ads.ads_wide_user_create_v3_1d
    过滤条件：dt <= '${date_var}' QUALIFY ROW_NUMBER() OVER (PARTITION BY COALESCE(user_id, match_id)

**分组维度**：1 / 2 / 3 / 4 / 5 / 9 /* drop table  ads.ads_bs_income_reg_day_report_v3; */ /* CREATE  TABLE  ads.ads_bs_income_reg_day_report_v3 ( */ /* `dt`                date       COMMENT '统计日期', */ /* `reg_date`                 varchar(11)       COMMENT '注册日期', */ /* `country_code`             varchar(10)     COMMENT '投放国家', */ /* `campaign_id`              varchar(50)     COMMENT '推广系列Id', */ /* `platform`                 bigint     COMMENT '平台 1-安卓 2-ios', */ /* `all_income`               double     COMMENT '总收入', */ /* `all_pay`                  double     COMMENT '内购+订阅总收入', */ /* `all_ad_income`            double     COMMENT '广告总收入', */ /* `days`                     bigint     COMMENT '注册日期和统计日期差值', */ /* `create_time`              dateTime   COMMENT '创建时间', */ /* `update_time`              dateTime   COMMENT '更新时间', */ /* `all_order`                double     COMMENT '内购收入', */ /* `all_subscription`         double     COMMENT '订阅收入', */ /* `all_subscription_net`     double     COMMENT '订阅净收入', */ /* `order_user_count`         bigint     COMMENT '内购用户数', */ /* `subscription_user_count`  bigint     COMMENT '订阅用户数', */ /* `all_income_fix`           double     COMMENT '总收入（修正后）', */ /* `all_ad_income_fix`        double     COMMENT '广告总收入（修正后）', */ /* `pay_net_amt`     double     COMMENT '内购净收入' */ /* ) */ /* PRIMARY KEY(`dt`,`reg_date`, `country_code`,`campaign_id`) */ /* PARTITION BY date_trunc('day', dt); */

**输出指标（聚合）**：
  - `all_income` = `COALESCE(SUM(a.all_income_amt), 0) AS all_income`
  - `all_pay` = `COALESCE(SUM(a.order_amt), 0) + COALESCE(SUM(a.subscription_amt), 0) AS all_pay`
  - `all_ad_income` = `COALESCE(SUM(a.ad_amt), 0) AS all_ad_income`
  - `all_order` = `COALESCE(SUM(a.order_amt), 0) AS all_order`
  - `all_subscription` = `COALESCE(SUM(a.subscription_amt), 0) AS all_subscription`
  - `all_subscription_net` = `COALESCE(SUM(a.subscription_net_amt), 0) AS all_subscription_net`
  - `order_user_count` = `COUNT(DISTINCT CASE WHEN a.is_order_user = 1 THEN a.user_id ELSE NULL END) AS order_user_count`
  - `subscription_user_count` = `COUNT(DISTINCT CASE WHEN a.is_subscription_user = 1 THEN a.user_id ELSE NULL END) AS subscription_user_count`
  - `all_income_fix` = `COALESCE(SUM(a.all_income_fix_amt), 0) AS all_income_fix`
  - `all_ad_income_fix` = `COALESCE(SUM(a.ad_amt_fix), 0) AS all_ad_income_fix`
  - `pay_net_amt` = `COALESCE(SUM(a.order_net_amt), 0) AS pay_net_amt`

**全部来源表**：ads.ads_wide_user_order_subscrible_ad_research_1d