# dwd.dwd_reg_ad_revenue_1d

## 业务说明

**定义**：统计按注册日、国家、广告活动划分的每日广告收入明细。

**使用场景**：投放优化师和商业化团队使用，追踪不同买量渠道和国家的新增用户后续每天的广告变现能力，评估投放ROI。


### 指标含义

- `SUM(all_ad_income)` — 每日产生的总广告收入汇总
- `SUM(all_ad_income_fix)` — 经过修正（如反作弊或汇率调整）后的总广告收入

---

文件：dwd/dwd_reg_ad_revenue_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t7`

**分组维度**：campaign_id / dt / reg_date / country_code

**输出指标（聚合）**：
  - `SUM(all_ad_income)` = `SUM(all_ad_income)`
  - `SUM(all_ad_income_fix)` = `SUM(all_ad_income_fix)`

**全部来源表**：