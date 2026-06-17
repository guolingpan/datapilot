# dwd.dwd_platform_ad_revenue_1d

## 业务说明

**定义**：按天统计各平台、各国家的广告总收入与新用户广告收入明细。

**使用场景**：商业化和运营团队用于监控各国家和平台的广告变现效率，评估新用户广告价值及核对修正后的实际收入。


### 指标含义

- `SUM(all_ad_income)` — 按平台和国家统计的每日总广告收入
- `SUM(new_ad_income)` — 按平台和国家统计的每日新用户广告收入
- `SUM(all_ad_income_fix)` — 经过汇率或扣量等调整后的每日总广告收入
- `SUM(new_ad_income_fix)` — 经过汇率或扣量等调整后的每日新用户广告收入

---

文件：dwd/dwd_platform_ad_revenue_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t7`

**分组维度**：platform / dt / country_code

**输出指标（聚合）**：
  - `SUM(all_ad_income)` = `SUM(all_ad_income)`
  - `SUM(new_ad_income)` = `SUM(new_ad_income)`
  - `SUM(all_ad_income_fix)` = `SUM(all_ad_income_fix)`
  - `SUM(new_ad_income_fix)` = `SUM(new_ad_income_fix)`

**全部来源表**：