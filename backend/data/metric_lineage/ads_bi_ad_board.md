# ads.ads_bi_ad_board

## 业务说明

**定义**：统计每日广告变现核心指标，面向商业化广告收益与展示分析场景。

**使用场景**：商业化产品和运营使用，用于监控广告收益、展示转化漏斗，评估各渠道变现效率，优化广告策略。


### 指标含义

- `dau` — 日活跃用户数，触发启动或互动事件的去重用户
- `ecpm` — 广告总收益，基于有效广告展示计算
- `impressions_cnt` — 广告展示总次数
- `impressions_unt` — 产生广告展示的去重用户数
- `impressions_cnt2` — 广告真实展示总次数
- `impressions_unt2` — 产生广告真实展示的去重用户数
- `show_cnt` — 广告位展示总次数
- `show_unt` — 产生广告位展示的去重用户数


### 过滤条件含义

- `event_name IN ('app_start', 'app_launch', 'interactive')` → 定义活跃用户：包含启动或互动行为
- `rev.ecpm > 0` → 仅统计产生实际广告收益的记录


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供用户基础属性与买量渠道维度
- `dwm.dwm_user_wide_active_1d` — 提供用户每日活跃状态
- `dwm.dwm_ad_user_ad_placement_show_1d` — 提供广告位展示数据
- `dwm.dwm_ad_user_ad_impressions_1d` — 提供广告实际展示数据
- `dwm.dwm_ad_user_ad_real_impressions_1d` — 提供广告真实有效展示数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供广告变现收益数据
- `dim.dim_admob_amt_fix_rate_info` — 提供广告收益汇率或修正系数

---

文件：ads/ads_bi_ad_board.sql
层级：ads

## CTE 血缘

### CTE: dimension

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, country_code, platform, os_version, app_language, app_version, campaign_id, campaign_name, short_play_code, short_play_name, channel, invest, optimizer, optimizer_group_id, optimizer_group_name, user_id, match_id, reg_tm
    过滤条件：WHERE dt <= '${date_var}'

### CTE: active

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, user_id, app_language, app_version, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive')

### CTE: ad

  [MAIN] `dwm.dwm_ad_user_ad_placement_show_1d`
    用到字段：dt, user_id, show_cnt, ad_placement
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_impressions_1d`
    用到字段：dt, user_id, show_cnt, ad_placement
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_real_impressions_1d`
    用到字段：dt, user_id, show_cnt, ad_placement
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `rev`
    用到字段：dt, country_code, ad_unit_id, user_id, ad_placement, ecpm
    过滤条件：WHERE rev.dt = '${date_var}' AND rev.ecpm > 0

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：rate, dt, ad_unit, country_code
    过滤条件：WHERE rev.dt = '${date_var}' AND rev.ecpm > 0

### CTE: dimension_v3

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, country_code, platform, os_version, app_language, app_version, campaign_id, campaign_name, short_play_code, short_play_name, channel, invest, optimizer, optimizer_group_id, optimizer_group_name, user_id, match_id
    过滤条件：WHERE dt <= '${date_var}'

### CTE: ad_v3

  [MAIN] `dwm.dwm_ad_user_ad_placement_show_1d`
    用到字段：dt, user_id, app_language, app_version, show_cnt, ad_placement
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_impressions_1d`
    用到字段：dt, user_id, app_language, app_version, show_cnt, ad_placement
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_real_impressions_1d`
    用到字段：dt, user_id, app_language, app_version, show_cnt, ad_placement
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `rev`
    用到字段：dt, country_code, ad_unit_id, user_id, ad_placement, app_language, app_version, ecpm
    过滤条件：WHERE rev.dt = '${date_var}' AND rev.ecpm > 0

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：rate, dt, ad_unit, country_code
    过滤条件：WHERE rev.dt = '${date_var}' AND rev.ecpm > 0

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：active

  [LEFT] `dimension`  别名 `acc`
    用到字段：user_type, country_code, platform, app_language, app_version, user_id
    JOIN ON：t1.user_id = acc.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10

**输出指标（聚合）**：
  - `dau` = `BITMAP_AGG(CASE WHEN t1.is_active = 1 THEN t1.user_id ELSE NULL END) AS dau`
  - `ecpm` = `SUM(t1.ecpm) AS ecpm`
  - `impressions_cnt` = `SUM(t1.impressions_cnt) AS impressions_cnt`
  - `impressions_unt` = `BITMAP_AGG(CASE WHEN t1.impressions_cnt > 0 THEN t1.user_id ELSE NULL END) AS impressions_unt`
  - `impressions_cnt2` = `SUM(t1.impressions_cnt2) AS impressions_cnt2`
  - `impressions_unt2` = `BITMAP_AGG(CASE WHEN t1.impressions_cnt2 > 0 THEN t1.user_id ELSE NULL END) AS impressions_unt2`
  - `show_cnt` = `SUM(show_cnt) AS show_cnt`
  - `show_unt` = `BITMAP_AGG(CASE WHEN t1.show_cnt > 0 THEN t1.user_id ELSE NULL END) AS show_unt`

**全部来源表**：ads.ads_wide_user_create_v3_1d | dwm.dwm_user_wide_active_1d | dwm.dwm_ad_user_ad_placement_show_1d | dwm.dwm_ad_user_ad_impressions_1d | dwm.dwm_ad_user_ad_real_impressions_1d | dwm.dwm_ad_user_ad_revenue_1d | dim.dim_admob_amt_fix_rate_info | dimension