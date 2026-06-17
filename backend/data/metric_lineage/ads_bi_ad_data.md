# ads.ads_bi_ad_data

## 业务说明

**定义**：统计每日用户活跃及广告展示、曝光与收益情况，面向广告变现分析场景。

**使用场景**：商业化运营与分析师使用，用于评估不同渠道及用户属性的广告变现效率，优化广告策略与提升收入。


### 指标含义

- `dau` — 日活跃用户数（触发启动或互动事件的去重人数）
- `ecpm` — 广告总收益（当日广告收益累加值）
- `impressions_cnt` — 广告真实曝光总次数
- `impressions_unt` — 触发广告真实曝光的总人数（去重）
- `show_cnt` — 广告展示发起总次数
- `show_unt` — 触发广告展示发起的总人数（去重）


### 过滤条件含义

- `WHERE dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive')` → 筛选触发App启动或互动事件的活跃行为
- `WHERE dt <= '${date_var}'` → 圈定历史至今的所有注册用户作为分析底表


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供用户基础属性及渠道归因维度信息
- `dwm.dwm_user_wide_active_1d` — 提供用户当日活跃状态判定依据
- `dwm.dwm_ad_user_ad_placement_show_1d` — 提供用户广告位展示次数数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户广告变现收益数据
- `dwm.dwm_ad_user_ad_real_impressions_1d` — 提供用户广告真实曝光次数数据

---

文件：ads/ads_bi_ad_data.sql
层级：ads

## CTE 血缘

### CTE: dimension

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, country_code, platform, os_version, app_language, app_version, campaign_id, campaign_name, short_play_code, short_play_name, channel, invest, optimizer, optimizer_group_id, optimizer_group_name, user_id, match_id, reg_tm
    过滤条件：WHERE dt <= '${date_var}'

### CTE: active

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, user_id, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive')

### CTE: ad

  [MAIN] `dwm.dwm_ad_user_ad_placement_show_1d`
    用到字段：dt, user_id, show_cnt, ad_placement
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ecpm, ad_placement
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_real_impressions_1d`
    用到字段：dt, user_id, show_cnt, ad_placement
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `dimension`
    用到字段：user_id

  [LEFT] `active`
    用到字段：user_id
    JOIN ON：dimension.user_id = active.user_id

  [LEFT] `ad`
    用到字段：ad_placement_type, ad_placement, ecpm, impressions_cnt, user_id, show_cnt
    JOIN ON：dimension.user_id = ad.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19

**输出指标（聚合）**：
  - `dau` = `BITMAP_AGG(active.user_id) AS dau`
  - `ecpm` = `SUM(ad.ecpm) AS ecpm`
  - `impressions_cnt` = `SUM(ad.impressions_cnt) AS impressions_cnt`
  - `impressions_unt` = `BITMAP_AGG(CASE WHEN ad.impressions_cnt > 0 THEN ad.user_id ELSE NULL END) AS impressions_unt`
  - `show_cnt` = `SUM(show_cnt) AS show_cnt`
  - `show_unt` = `BITMAP_AGG(CASE WHEN ad.show_cnt > 0 THEN ad.user_id ELSE NULL END) AS show_unt`

**全部来源表**：ads.ads_wide_user_create_v3_1d | dwm.dwm_user_wide_active_1d | dwm.dwm_ad_user_ad_placement_show_1d | dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_ad_user_ad_real_impressions_1d | dimension | active | ad