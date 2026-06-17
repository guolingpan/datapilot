# ads.ads_bi_audience_ad_data_1d

## 业务说明

**定义**：统计每日各受众群体的广告展示、曝光、收入及活跃情况，用于广告受众分析。

**使用场景**：商业化运营和产品团队使用，用于评估不同受众群体的广告变现效率、曝光转化及活跃度，优化广告投放策略。


### 指标含义

- `placement_show_cnt` — 广告位展示总次数（事件为广告位展示的次数求和）
- `real_impressions_cnt` — 广告真实曝光总次数（事件为真实曝光的次数求和）
- `real_impressions_unt` — 广告真实曝光总人数（按真实曝光事件的用户ID去重）
- `ad_amount` — 广告总收入金额（事件为广告收入的金额求和）
- `dau` — 日活跃用户数（关联活跃表按用户ID去重统计）


### 过滤条件含义

- `event_name IN ('app_start', 'app_launch', 'interactive')` → 筛选启动或有交互行为的活跃用户
- `eventType IN ('ad_placement_show', 'ad_revenue', 'ad_real_impressions')` → 筛选广告展示、曝光和收入核心事件
- `eventType IN ('ad_placement_show', 'ad_revenue', 'ad_real_impressions')` → 筛选广告展示、曝光和收入核心事件


### 来源表作用

- `dwm.dwm_user_wide_active_1d` — 提供每日活跃用户明细，用于计算DAU
- `src.l_bs_ad_event_record` — 提供底层广告事件流水数据
- `dim.dim_mg_audiences_view` — 提供受众群体维度信息及广告事件

---

文件：ads/ads_bi_audience_ad_data_1d.sql
层级：ads

## CTE 血缘

### CTE: active

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, user_id, platform, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive')

### CTE: ad_data

  [MAIN] `src.l_bs_ad_event_record`  别名 `a`
    用到字段：platform, day, userId, unitId, audienceId, adPlacement, eventType, ecpm
    过滤条件：WHERE "day" = '${date_var}' AND eventType IN ('ad_placement_show', 'ad_revenue', 'ad_real_impressions')

  [MAIN] `dim.dim_mg_audiences_view`  别名 `b`
    用到字段：platform, day, userId, unitId, audienceId, audiences_name, adPlacement, eventType, id, ecpm
    过滤条件：WHERE "day" = '${date_var}' AND eventType IN ('ad_placement_show', 'ad_revenue', 'ad_real_impressions')

## 最终 SELECT 血缘

  [MAIN] `ad_data`  别名 `a`
    用到字段：ad_unit_id, audience_id, audience_name, ad_placement, dt, platform, placement_show_cnt, real_impressions_cnt, user_id, ad_amount, audienceId

  [LEFT] `active`  别名 `b`
    用到字段：dt, platform, user_id, audiences_name, id
    JOIN ON：a.dt = b.dt AND a.user_id = b.user_id AND a.platform = b.platform

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7

**输出指标（聚合）**：
  - `placement_show_cnt` = `SUM(CASE WHEN event_type = 'ad_placement_show' THEN a.placement_show_cnt ELSE 0 END) AS placement_show_cnt`
  - `real_impressions_cnt` = `SUM(CASE WHEN event_type = 'ad_real_impressions' THEN a.real_impressions_cnt ELSE 0 END) AS real_impressions_cnt`
  - `real_impressions_unt` = `BITMAP_AGG(CASE WHEN event_type = 'ad_real_impressions' THEN a.user_id ELSE NULL END) AS real_impressions_unt`
  - `ad_amount` = `SUM(CASE WHEN event_type = 'ad_revenue' THEN a.ad_amount ELSE 0 END) AS ad_amount`
  - `dau` = `BITMAP_AGG(b.user_id) AS dau`

**全部来源表**：dwm.dwm_user_wide_active_1d | src.l_bs_ad_event_record | dim.dim_mg_audiences_view | ad_data | active