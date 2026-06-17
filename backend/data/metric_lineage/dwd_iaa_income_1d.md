# dwd.dwd_iaa_income_1d

## 业务说明

**定义**：统计每日各短剧的自然与非自然广告收入明细数据。

**使用场景**：供短剧运营和商业化团队使用，用于评估各短剧的广告变现能力及ROI分析。


### 指标含义

- `iaa_income_natural` — 短剧自然流量广告收入，结合实际系数折算
- `iaa_income_other` — 短剧其他流量广告收入，结合实际系数折算


### 来源表作用

- `t1` — 提供短剧原始广告收入及基础维度信息
- `dwd.dwd_real_items_1d` — 提供国家及广告单元级别的真实折算系数

---

文件：dwd/dwd_iaa_income_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

  [LEFT] `dwd.dwd_real_items_1d`  别名 `t2`
    用到字段：dt, real_items, country_code, ad_unit_id
    JOIN ON：t1.country_code = t2.country_code AND t1.ad_unit_id = t2.ad_unit_id AND t1.dt = t2.dt

**分组维度**：t1.short_play_id / t1.dt

**输出指标（聚合）**：
  - `iaa_income_natural` = `SUM(t1.iaa_income_natural * COALESCE(t2.real_items, 1)) AS iaa_income_natural`
  - `iaa_income_other` = `SUM(t1.iaa_income_other * COALESCE(t2.real_items, 1)) AS iaa_income_other`

**全部来源表**：dwd.dwd_real_items_1d