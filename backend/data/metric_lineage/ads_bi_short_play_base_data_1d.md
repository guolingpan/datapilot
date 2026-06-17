# ads.ads_bi_short_play_base_data_1d

## 业务说明

**定义**：统计短剧基础信息及标签数据的日级报表，用于短剧业务日常分析。

**使用场景**：短剧运营和数据分析师使用，用于查看短剧基础属性与标签分类，辅助短剧排播及内容评估。


### 来源表作用

- `ads.ads_wide_short_play_base_data_1d` — 提供短剧基础宽表数据及标签信息。
- `dim.dim_short_play_id_info` — 补充短剧ID相关的基础维度属性信息。

---

文件：ads/ads_bi_short_play_base_data_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_wide_short_play_base_data_1d`  别名 `a`
    用到字段：short_play_code, label_name, short_play_id
    过滤条件：WHERE dt = '${date_var}'

  [LEFT] 内联子查询 `b`
    来源表：dim.dim_short_play_id_info

**全部来源表**：ads.ads_wide_short_play_base_data_1d