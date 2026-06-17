# ads.ads_bs_day_stats_v3

## 业务说明

**定义**：每日业务整体收支统计报表，用于监控大盘收入、成本及净利润。

**使用场景**：管理层和财务人员使用，用于评估每日整体业务盈利情况、广告及订阅收入占比，辅助制定预算和投放策略。


### 指标含义

- `all_income` — 每日总收入汇总金额。
- `all_pay` — 每日总支付汇总金额。
- `all_ad_income` — 每日总广告收入汇总金额。
- `all_cost` — 每日总投放花费成本汇总。
- `all_order` — 每日总订单金额汇总。
- `all_subscription` — 每日总订阅金额汇总。
- `all_income_fix` — 每日修正后的总收入汇总金额。
- `all_ad_income_fix` — 每日修正后的总广告收入汇总金额。
- `all_income_net` — 每日净收入，含订阅、广告及扣除分段抽成后的订单收入。
- `all_cost_net` — 每日净成本或净花费汇总金额。


### 来源表作用

- `ads.ads_bs_day_report_v3` — 提供每日各项收入、成本的基础汇总数据。

---

文件：ads/ads_bs_day_stats_v3_bak.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_bs_day_report_v3`  别名 `t1`
    用到字段：all_income, all_pay, all_ad_income, spend, all_order, all_subscription, all_income_fix, all_ad_income_fix, spend_net, dt, all_subscription_net
    过滤条件：/*     left join */ /* ( */ /*     select */ /*         t2.rebates */ /*     from ods.hi_rebates_config t2 */ /*     WHERE t2.effective_date <= '${date_var}' and t2.channel_name is null */ /*     order by */ /*         t2.effective_date desc */ /*     limit 1 */ /* ) t3 */ /* on 1=1 */ WHERE t1.dt = '${date_var}'

**输出指标（聚合）**：
  - `all_income` = `SUM(t1.all_income) AS all_income`
  - `all_pay` = `SUM(t1.all_pay) AS all_pay`
  - `all_ad_income` = `SUM(t1.all_ad_income) AS all_ad_income`
  - `all_cost` = `SUM(t1.spend) AS all_cost`
  - `all_order` = `SUM(t1.all_order) AS all_order`
  - `all_subscription` = `SUM(t1.all_subscription) AS all_subscription`
  - `all_income_fix` = `SUM(t1.all_income_fix) AS all_income_fix`
  - `all_ad_income_fix` = `SUM(t1.all_ad_income_fix) AS all_ad_income_fix`
  - `all_income_net` = `SUM(t1.all_subscription_net) + SUM(t1.all_ad_income_fix) + SUM(CASE WHEN t1.dt < '2024-01-05' THEN t1.all_order * 0.85 ELSE t1.all_order * 0.7 END) AS all_income_net`
  - `all_cost_net` = `SUM(t1.spend_net) AS all_cost_net`

**全部来源表**：ads.ads_bs_day_report_v3