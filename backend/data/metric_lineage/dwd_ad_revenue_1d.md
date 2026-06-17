# dwd.dwd_ad_revenue_1d

## 业务说明

**定义**：按广告活动和国家统计的每日广告收入及展示明细表。

**使用场景**：商业化和投放团队使用，用于评估各广告活动的ROI、新老用户广告变现能力及收入修正情况。


### 指标含义

- `SUM(all_ad_income)` — 总广告收入，按活动和国家汇总
- `SUM(user_ad_count)` — 总用户广告行为次数（展示或点击）
- `SUM(new_ad_income)` — 新用户产生的广告收入汇总
- `SUM(new_user_ad_count)` — 新用户广告行为次数（展示或点击）
- `SUM(all_ad_income_fix)` — 修正后的总广告收入（处理异常或延迟数据）
- `SUM(new_ad_income_fix)` — 修正后的新用户广告收入

---

文件：dwd/dwd_ad_revenue_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t7`

**分组维度**：campaign_id / dt / country_code

**输出指标（聚合）**：
  - `SUM(all_ad_income)` = `SUM(all_ad_income)`
  - `SUM(user_ad_count)` = `SUM(user_ad_count)`
  - `SUM(new_ad_income)` = `SUM(new_ad_income)`
  - `SUM(new_user_ad_count)` = `SUM(new_user_ad_count)`
  - `SUM(all_ad_income_fix)` = `SUM(all_ad_income_fix)`
  - `SUM(new_ad_income_fix)` = `SUM(new_ad_income_fix)`

**全部来源表**：