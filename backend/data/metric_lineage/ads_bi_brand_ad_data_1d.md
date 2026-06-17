# ads.ads_bi_brand_ad_data_1d

## 业务说明

**定义**：统计短剧内品牌广告的每日曝光与点击数据，用于广告效果分析。

**使用场景**：商业化运营和广告优化师使用，用于评估短剧品牌广告的转化漏斗，优化投放策略。


### 指标含义

- `impression_cnt` — 品牌广告的每日总曝光次数
- `impression_unt` — 品牌广告的每日曝光去重总人数
- `click_cnt` — 品牌广告的每日总点击次数
- `click_unt` — 品牌广告的每日点击去重总人数


### 过滤条件含义

- `a.event_name IN ('brand_ad_impression', 'brand_ad_click')` → 仅筛选品牌广告的曝光与点击事件
- `NOT short_play_code IS NULL AND NOT brand_ad_id IS NULL` → 剔除未关联具体短剧或广告的脏数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端用户行为事件的底层明细数据

---

文件：ads/ads_bi_brand_ad_data_1d.sql
层级：ads

## CTE 血缘

### CTE: brand_ad

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, event_name, user_id, event_extra, event_id, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('brand_ad_impression', 'brand_ad_click')

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `im`
    来源表：brand_ad
    过滤条件：event_name = 'brand_ad_impression' AND NOT short_play_code IS NULL AND NOT brand_ad_id IS NULL

  [LEFT] 内联子查询 `cl`
    来源表：brand_ad
    过滤条件：event_name = 'brand_ad_click' AND NOT short_play_code IS NULL AND NOT brand_ad_id IS NULL

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `impression_cnt` = `SUM(im.impression_cnt) AS impression_cnt`
  - `impression_unt` = `BITMAP_AGG(im.user_id) AS impression_unt`
  - `click_cnt` = `SUM(cl.click_cnt) AS click_cnt`
  - `click_unt` = `BITMAP_AGG(cl.user_id) AS click_unt`

**全部来源表**：dwd.dwd_flow_app_event_all_view