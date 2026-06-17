# ads.ads_personalize_content_meta_1d

## 业务说明

**定义**：统计每日用户个性化内容偏好元数据，面向推荐系统特征构建。

**使用场景**：推荐算法工程师和运营人员使用，用于分析用户画像特征，优化个性化推荐策略和内容分发效率。


### 来源表作用

- `dim.dim_u` — 提供用户基础属性与画像维度信息

---

文件：ads/ads_personalize_content_meta_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `h`
    来源表：dim.dim_u

**全部来源表**：