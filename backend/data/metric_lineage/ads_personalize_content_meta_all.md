# ads.ads_personalize_content_meta_all

## 业务说明

**定义**：提供个性化推荐内容元数据全量信息，用于内容画像与推荐分析。

**使用场景**：算法工程师和内容运营使用。用于评估推荐内容池质量、优化个性化分发策略及内容标签体系建设。


### 来源表作用

- `ads.ads_personalize_content_meta_1d` — 提供每日更新的个性化内容元数据基础信息

---

文件：ads/ads_personalize_content_meta_all.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] `ads.ads_personalize_content_meta_1d`
    过滤条件：WHERE dt = '${date_var}'

**全部来源表**：ads.ads_personalize_content_meta_1d