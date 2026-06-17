# ads.ads_ad_scene_metrics

## 业务说明

**定义**：统计APP开屏广告场景的展示与真实曝光指标，用于广告效果分析。

**使用场景**：商业化运营和产品经理使用，用于监控开屏广告的展示漏斗，评估广告触达效果及排查展示异常。


### 指标含义

- `ads_scene_show_count` — 开屏广告真实曝光次数（筛选开屏类型及真实曝光事件）
- `ads_scene_count` — 开屏广告位展示次数（筛选开屏类型及广告位展示事件）


### 过滤条件含义

- `event_name IN ('ad_real_impressions', 'ad_placement_show')` → 仅筛选广告真实曝光和广告位展示事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端用户行为事件的底层明细数据

---

文件：ads/ads_ad_scene_metrics.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_flow_app_event_all_view
    过滤条件：dt = '${date_var}' AND event_name IN ('ad_real_impressions', 'ad_placement_show')

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `ads_scene_show_count` = `COUNT(CASE WHEN a.event_name = 'ad_real_impressions' AND GET_JSON_OBJECT(a.event_extra, '$.type') = 'appopen' THEN a.user_id ELSE NULL END) AS ads_scene_show_count`
  - `ads_scene_count` = `COUNT(CASE WHEN a.event_name = 'ad_placement_show' AND GET_JSON_OBJECT(a.event_extra, '$.type') = 'appopen' THEN a.user_id ELSE NULL END) AS ads_scene_count`

**全部来源表**：