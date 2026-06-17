# dwd.dwd_natural_ad_fix_1d

## 业务说明

**定义**：统计每日各短剧、国家、平台的自然量广告原始收入及修正后收入。

**使用场景**：商业化与运营团队用于评估短剧真实的广告变现能力，辅助ROI分析、渠道买量决策及收入核算。


### 指标含义

- `SUM(all_ad_income)` — 原始总广告收入汇总
- `SUM(new_ad_income)` — 原始新增用户广告收入汇总
- `all_ad_income_fix` — 原始总收入乘以真实系数得出的修正总收入
- `new_ad_income_fix` — 原始新增收入乘以真实系数得出的修正新增收入


### 来源表作用

- `内联子查询 t1` — 提供原始自然量广告收入明细数据
- `dwd.dwd_real_items_1d` — 提供广告单元的真实系数用于收入修正

---

文件：dwd/dwd_natural_ad_fix_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

  [LEFT] `dwd.dwd_real_items_1d`  别名 `t2`
    用到字段：dt, real_items, country_code, ad_unit_id
    JOIN ON：t1.country_code = t2.country_code AND t1.ad_unit_id = t2.ad_unit_id AND t1.dt = t2.dt

**分组维度**：t1.short_play_id / t1.dt / t1.platform / t1.country_code

**输出指标（聚合）**：
  - `SUM(all_ad_income)` = `SUM(all_ad_income)`
  - `SUM(new_ad_income)` = `SUM(new_ad_income)`
  - `all_ad_income_fix` = `SUM(t1.all_ad_income * COALESCE(t2.real_items, 1)) AS all_ad_income_fix`
  - `new_ad_income_fix` = `SUM(t1.new_ad_income * COALESCE(t2.real_items, 1)) AS new_ad_income_fix`

**全部来源表**：dwd.dwd_real_items_1d