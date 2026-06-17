# ads.ads_bi_activity_sku_ltv_info_mid

## 业务说明

**定义**：统计各营销活动下具体商品(SKU)的用户生命周期价值(LTV)中间表

**使用场景**：运营和商品团队使用，用于评估不同营销活动及SKU的长期拉新变现能力，优化投放ROI


### 来源表作用

- `t1` — 提供活动、SKU及用户维度的基础聚合数据

---

文件：ads/ads_bi_activity_sku_ltv_info_mid.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：