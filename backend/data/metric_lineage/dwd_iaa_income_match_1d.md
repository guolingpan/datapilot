# dwd.dwd_iaa_income_match_1d

## 业务说明

**定义**：统计每日各短剧的广告匹配收入明细，用于短剧广告变现分析。

**使用场景**：商业化和短剧运营团队使用，评估各短剧广告创收能力，指导短剧投流、内容优化及变现策略调整。


### 指标含义

- `iaa_income_match` — 短剧广告匹配总收入，由基础广告收入乘以真实系数汇总得出。


### 过滤条件含义

- `event_name = 'ad_impressions'` → 筛选广告曝光事件数据


### 来源表作用

- `src.src_app_event_all` — 提供基础广告曝光及初步收入数据
- `dwd.dwd_real_items_1d` — 提供国家及广告单元维度的真实系数

---

文件：dwd/dwd_iaa_income_match_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：src.src_app_event_all
    过滤条件：event_name = 'ad_impressions' AND day

  [LEFT] `dwd.dwd_real_items_1d`  别名 `t2`
    用到字段：dt, real_items, country_code, ad_unit_id
    JOIN ON：t1.country_code = t2.country_code AND t1.ad_unit_id = t2.ad_unit_id AND t1.dt = t2.dt

**分组维度**：t1.short_play_id / t1.dt

**输出指标（聚合）**：
  - `iaa_income_match` = `SUM(t1.iaa_income_match * COALESCE(t2.real_items, 1)) AS iaa_income_match`

**全部来源表**：dwd.dwd_real_items_1d