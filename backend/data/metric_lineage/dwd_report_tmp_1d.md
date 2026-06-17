# dwd.dwd_report_tmp_1d

## 业务说明

**定义**：按天、国家和广告计划统计的广告投放效果与转化明细数据。

**使用场景**：市场优化师用于追踪各广告计划在不同国家的投放成本、获客效果及退款情况，以调整广告投放策略。


### 指标含义

- `SUM(active_user_count)` — 广告带来的活跃用户总数
- `SUM(spend)` — 广告账面总花费
- `SUM(spend_net)` — 广告实际净花费（扣除折扣或返点）
- `SUM(clicks)` — 广告被点击的总次数
- `SUM(impressions)` — 广告有效曝光总次数
- `SUM(gross_impressions)` — 广告原始总曝光次数（含无效曝光）
- `SUM(new_user_count)` — 广告带来的新增用户总数
- `SUM(subscription_refund_count)` — 带来的用户产生的订阅退款总次数
- `SUM(new_user_subscription_refund_count)` — 带来的新用户产生的订阅退款总次数
- `SUM(pv)` — 广告落地页或应用内页面浏览总次数
- `SUM(button_clicks)` — 页面内按钮被点击的总次数
- `MAX(cost_update_time)` — 广告花费数据的最后更新时间

---

文件：dwd/dwd_report_tmp_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t7`

**分组维度**：campaign_id / dt / country_code

**输出指标（聚合）**：
  - `SUM(active_user_count)` = `SUM(active_user_count)`
  - `SUM(spend)` = `SUM(spend)`
  - `SUM(spend_net)` = `SUM(spend_net)`
  - `SUM(clicks)` = `SUM(clicks)`
  - `SUM(impressions)` = `SUM(impressions)`
  - `SUM(gross_impressions)` = `SUM(gross_impressions)`
  - `SUM(new_user_count)` = `SUM(new_user_count)`
  - `SUM(subscription_refund_count)` = `SUM(subscription_refund_count)`
  - `SUM(new_user_subscription_refund_count)` = `SUM(new_user_subscription_refund_count)`
  - `SUM(pv)` = `SUM(pv)`
  - `SUM(button_clicks)` = `SUM(button_clicks)`
  - `MAX(cost_update_time)` = `MAX(cost_update_time)`

**全部来源表**：