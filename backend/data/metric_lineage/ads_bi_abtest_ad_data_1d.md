# ads.ads_bi_abtest_ad_data_1d

## 业务说明

**定义**：每日AB测试广告核心指标统计表，用于评估广告实验效果。

**使用场景**：商业化产品经理和分析师使用，通过对比不同实验组的广告曝光、收入及DAU，决策最优广告策略。


### 指标含义

- `placement_show_cnt` — 广告位展示总次数（基于展示事件求和）
- `real_impressions_cnt` — 广告真实曝光总次数（基于曝光事件求和）
- `real_impressions_unt` — 广告真实曝光去重用户数
- `ad_amount` — 广告总收入金额（基于收入事件求和）
- `dau` — 日活跃去重用户数


### 过滤条件含义

- `event_name IN ('app_start', 'app_launch', 'interactive')` → 筛选启动或交互事件界定活跃用户
- `eventType IN ('ad_placement_show', 'ad_revenue', 'ad_real_impressions')` → 仅保留广告展示、曝光和收入事件
- `eventType IN ('ad_placement_show', 'ad_revenue', 'ad_real_impressions')` → 仅保留广告展示、曝光和收入事件


### 来源表作用

- `dwm.dwm_user_wide_active_1d` — 提供日活跃用户明细用于计算DAU
- `src.l_bs_ad_event_record` — 提供广告展示、曝光、收入基础明细
- `dim.dim_mg_audiences_view` — 提供广告受众及AB测试策略维度信息

---

文件：ads/ads_bi_abtest_ad_data_1d.sql
层级：ads

## CTE 血缘

### CTE: active

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, user_id, platform, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive')

### CTE: ad_data

  [MAIN] `src.l_bs_ad_event_record`  别名 `a`
    用到字段：platform, day, userId, unitId, audienceId, adPlacement, abTestId, strategyId, eventType, ecpm
    过滤条件：WHERE "day" = '${date_var}' AND eventType IN ('ad_placement_show', 'ad_revenue', 'ad_real_impressions')

  [MAIN] `dim.dim_mg_audiences_view`  别名 `b`
    用到字段：platform, day, userId, unitId, audienceId, audiences_name, adPlacement, abTestId, strategyId, eventType, id, ecpm
    过滤条件：WHERE "day" = '${date_var}' AND eventType IN ('ad_placement_show', 'ad_revenue', 'ad_real_impressions')

## 最终 SELECT 血缘

  [MAIN] `ad_data`  别名 `a`
    用到字段：ad_unit_id, audience_id, audience_name, ad_placement, ab_test_id, strategy_id, dt, platform, placement_show_cnt, real_impressions_cnt, user_id, ad_amount, audienceId

  [LEFT] `active`  别名 `b`
    用到字段：dt, platform, user_id, audiences_name, id
    JOIN ON：a.dt = b.dt AND a.user_id = b.user_id AND a.platform = b.platform

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9

**输出指标（聚合）**：
  - `placement_show_cnt` = `SUM(CASE WHEN event_type = 'ad_placement_show' THEN a.placement_show_cnt ELSE 0 END) AS placement_show_cnt`
  - `real_impressions_cnt` = `SUM(CASE WHEN event_type = 'ad_real_impressions' THEN a.real_impressions_cnt ELSE 0 END) AS real_impressions_cnt`
  - `real_impressions_unt` = `BITMAP_AGG(CASE WHEN event_type = 'ad_real_impressions' THEN a.user_id ELSE NULL END) AS real_impressions_unt`
  - `ad_amount` = `SUM(CASE WHEN event_type = 'ad_revenue' THEN a.ad_amount ELSE 0 END) AS ad_amount`
  - `dau` = `BITMAP_AGG(b.user_id) AS dau`

**全部来源表**：dwm.dwm_user_wide_active_1d | src.l_bs_ad_event_record | dim.dim_mg_audiences_view | ad_data | active