# PARTITION

## 业务说明

**定义**：统计每日各短剧、广告计划及优化师维度的活跃用户与广告变现核心指标。

**使用场景**：优化师与商业化团队使用。用于评估各短剧和投放计划的广告变现效率，指导买量投放策略与广告位优化。


### 指标含义

- `short_play_name` — 用户归属的短剧名称
- `campaign_name` — 用户来源的买量广告计划名称
- `optimizer_group_name` — 负责投放的优化师团队名称
- `dau` — 日活跃用户数（触发启动或互动事件的去重人数）
- `ad_revenue` — 产生的广告总收入
- `impression_cnt` — 广告真实曝光总次数
- `impression_uv` — 产生广告真实曝光的去重人数
- `placement_show_cnt` — 广告位展示总次数
- `placement_show_uv` — 产生广告位展示的去重人数
- `impression_user_bitmap` — 广告曝光用户集合（用于后续交叉去重分析）


### 过滤条件含义

- `NOT user_id IS NULL AND event_name IN ('app_start', 'app_launch', 'Interactive')` → 筛选真实触发App启动或互动的活跃用户
- `WHERE NOT user_id IS NULL` → 剔除无用户标识的异常广告数据


### 来源表作用

- `dwm.dwm_ad_user_ad_placement_show_1d` — 提供用户维度的广告位展示明细数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户维度的广告变现收入明细数据
- `dwm.dwm_ad_user_ad_real_impressions_1d` — 提供用户维度的广告真实曝光明细数据
- `dwm.dwm_user_wide_active_1d` — 提供每日活跃用户基础盘数据
- `ads.ads_wide_user_create_v3_1d` — 提供用户归属的短剧、计划等维度信息

---

文件：ads/ads_wide_ad_metrics_v3_1d.sql
层级：ads

## CTE 血缘

### CTE: ad_scene_mapping

  [MAIN] `dwm.dwm_ad_user_ad_placement_show_1d`
    用到字段：ad_placement, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：ad_placement, dt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_real_impressions_1d`
    用到字段：ad_placement, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: ad_fact_union

  [MAIN] `dwm.dwm_ad_user_ad_placement_show_1d`  别名 `p`
    用到字段：dt, user_id, ad_placement, show_cnt
    过滤条件：WHERE p.dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `r`
    用到字段：dt, user_id, ad_placement, ecpm
    过滤条件：WHERE r.dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_real_impressions_1d`  别名 `i`
    用到字段：dt, user_id, ad_placement, show_cnt
    过滤条件：WHERE i.dt = '${date_var}'

### CTE: active_users

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：user_id, event_name, dt
    过滤条件：WHERE dt = '${date_var}' AND NOT user_id IS NULL AND event_name IN ('app_start', 'app_launch', 'Interactive')

### CTE: fact_users

  [MAIN] `ad_fact_union`
    用到字段：user_id
    过滤条件：WHERE NOT user_id IS NULL

### CTE: base_user_ids

  [MAIN] `active_users`
    用到字段：user_id

  [MAIN] `fact_users`
    用到字段：user_id

### CTE: base_users_dedup

  [MAIN] `base_user_ids`  别名 `t`
    用到字段：user_id

  [MAIN] `active_users`  别名 `a`
    用到字段：user_id

### CTE: user_dim

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：user_id, match_id, country_code, platform, app_language, app_version, channel, short_play_code, short_play_name, campaign_id, campaign_name, optimizer_group_id, optimizer_group_name, optimizer, invest, reg_tm, dt
    过滤条件：WHERE dt <= '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `base_users_dedup`  别名 `b`
    用到字段：dt, user_id, is_active

  [LEFT] `user_dim`  别名 `u`
    用到字段：country_code, platform, app_language, app_version, channel, short_play_code, campaign_id, optimizer_group_id, optimizer, invest, short_play_name, campaign_name, optimizer_group_name, uid_key, ref_dt
    JOIN ON：b.user_id = u.uid_key

  [CROSS] `ad_scene_mapping`  别名 `s`
    用到字段：ad_scene_type, ad_placement

  [LEFT] `ad_fact_union`  别名 `f`
    用到字段：impression_user_bitmap, placement_show_user_bitmap, ad_revenue, impression_cnt, placement_show_cnt, ad_placement, dt, user_id
    JOIN ON：b.dt = f.dt AND b.user_id = f.user_id AND s.ad_placement = f.ad_placement

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15

**输出指标（聚合）**：
  - `short_play_name` = `MAX(u.short_play_name) AS short_play_name`
  - `campaign_name` = `MAX(u.campaign_name) AS campaign_name`
  - `optimizer_group_name` = `MAX(u.optimizer_group_name) AS optimizer_group_name`
  - `dau` = `BITMAP_UNION(CASE WHEN b.is_active = 1 THEN TO_BITMAP(b.user_id) END) AS dau`
  - `ad_revenue` = `COALESCE(SUM(f.ad_revenue), 0) AS ad_revenue`
  - `impression_cnt` = `COALESCE(SUM(f.impression_cnt), 0) AS impression_cnt`
  - `impression_uv` = `BITMAP_UNION_COUNT(f.impression_user_bitmap) AS impression_uv`
  - `placement_show_cnt` = `COALESCE(SUM(f.placement_show_cnt), 0) AS placement_show_cnt`
  - `placement_show_uv` = `BITMAP_UNION_COUNT(f.placement_show_user_bitmap) AS placement_show_uv`
  - `impression_user_bitmap` = `BITMAP_UNION(f.impression_user_bitmap) AS impression_user_bitmap`
  - `placement_show_user_bitmap` = `BITMAP_UNION(f.placement_show_user_bitmap) AS placement_show_user_bitmap`

**全部来源表**：dwm.dwm_ad_user_ad_placement_show_1d | dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_ad_user_ad_real_impressions_1d | dwm.dwm_user_wide_active_1d | ad_fact_union | active_users | fact_users | base_user_ids | ads.ads_wide_user_create_v3_1d | base_users_dedup | user_dim | ad_scene_mapping