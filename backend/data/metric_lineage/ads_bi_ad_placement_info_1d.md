# ads.ads_bi_ad_placement_info_1d

## 业务说明

**定义**：统计每日各广告位的展示、曝光、收入及渗透率等核心指标。

**使用场景**：商业化运营和产品经理使用，用于评估广告位变现效率、用户广告体验及优化广告策略。


### 指标含义

- `dau` — 日活跃用户数（去重用户数）
- `BITMAP_COUNT(BITMAP_UNION(a.ad_placement_show_user_cnt)) / N` — 广告位展示渗透率（展示用户数/DAU）
- `MAX(ad_placement_show_cnt) / NULLIF(BITMAP_COUNT(BITMAP_UNIO` — 人均广告位展示次数（展示总次数/DAU）
- `MAX(ad_real_impressions_cnt) / NULLIF(MAX(ad_placement_show_` — 广告位曝光率（实际曝光次数/展示次数）
- `MAX(ad_real_impressions_cnt) / NULLIF(BITMAP_COUNT(BITMAP_UN` — 人均广告曝光次数（实际曝光次数/DAU）
- `MAX(ad_income)` — 广告总收入
- `MAX(ad_income) * 1000 / NULLIF(MAX(ad_real_impressions_cnt),` — 千次曝光收益(eCPM)（收入*1000/曝光数）


### 来源表作用

- `dwm.dwm_ad_user_ad_placement_show_1d` — 提供广告位展示次数和展示用户数
- `dwm.dwm_ad_user_ad_real_impressions_1d` — 提供广告实际曝光次数
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供广告变现收入数据
- `dwm.dwm_user_wide_active_1d` — 提供大盘日活跃用户数(DAU)基准

---

文件：ads/ads_bi_ad_placement_info_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm.dwm_ad_user_ad_placement_show_1d
    过滤条件：dt = '${date_var}'

  [LEFT] 内联子查询 `b`
    来源表：dwm.dwm_ad_user_ad_real_impressions_1d
    过滤条件：dt = '${date_var}'

  [LEFT] 内联子查询 `c`
    来源表：dwm.dwm_ad_user_ad_revenue_1d
    过滤条件：dt = '${date_var}'

  [LEFT] 内联子查询 `d`
    来源表：dwm.dwm_user_wide_active_1d
    过滤条件：dt = '${date_var}'

**分组维度**：1 / 2 / 3 / 4 / 5

**输出指标（聚合）**：
  - `dau` = `BITMAP_UNION(d.dau) AS dau`
  - `BITMAP_COUNT(BITMAP_UNION(a.ad_placement_show_user_cnt)) / N` = `BITMAP_COUNT(BITMAP_UNION(a.ad_placement_show_user_cnt)) / NULLIF(BITMAP_COUNT(BITMAP_UNION(d.dau)), 0)`
  - `MAX(ad_placement_show_cnt) / NULLIF(BITMAP_COUNT(BITMAP_UNIO` = `MAX(ad_placement_show_cnt) / NULLIF(BITMAP_COUNT(BITMAP_UNION(d.dau)), 0)`
  - `MAX(ad_real_impressions_cnt) / NULLIF(MAX(ad_placement_show_` = `MAX(ad_real_impressions_cnt) / NULLIF(MAX(ad_placement_show_cnt), 0)`
  - `MAX(ad_real_impressions_cnt) / NULLIF(BITMAP_COUNT(BITMAP_UN` = `MAX(ad_real_impressions_cnt) / NULLIF(BITMAP_COUNT(BITMAP_UNION(d.dau)), 0)`
  - `MAX(ad_income)` = `MAX(ad_income)`
  - `MAX(ad_income) * 1000 / NULLIF(MAX(ad_real_impressions_cnt),` = `MAX(ad_income) * 1000 / NULLIF(MAX(ad_real_impressions_cnt), 0)`

**全部来源表**：