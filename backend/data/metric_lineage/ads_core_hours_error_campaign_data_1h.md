# ads.ads_core_hours_error_campaign_data_1h

## 业务说明

**定义**：统计核心时段每小时异常广告计划数量，用于短剧广告投放监控。

**使用场景**：广告投放优化师和运维人员使用，用于小时级监控核心时段广告计划异常，及时排查止损。


### 指标含义

- `error_count` — 异常广告计划数（按计划ID去重统计）


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告计划匹配明细及异常基础数据
- `dim.dim_short_play_info_view` — 提供短剧维度信息以关联短剧属性

---

文件：ads/ads_core_hours_error_campaign_data_1h.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_ad_bs_ad_match_view
    过滤条件：dt = '${date_var}'

  [LEFT] `dim.dim_short_play_info_view`  别名 `b`
    用到字段：short_play_code
    JOIN ON：a.short_play_code = b.short_play_code

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `error_count` = `COUNT(DISTINCT campaign_id) AS error_count`

**全部来源表**：dim.dim_short_play_info_view