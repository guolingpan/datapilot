# ads.ads_bi_user_follow_up_drama_info

## 业务说明

**定义**：统计用户追剧行为与偏好信息，面向内容运营与用户增长场景

**使用场景**：内容运营和BI团队使用，用于分析用户追剧习惯、评估剧集吸引力及制定精准推荐策略


### 指标含义

- `total_follow_days` — 用户连续追剧的总天数
- `drama_finish_rate` — 用户追剧的完播率（看完集数/总集数）
- `total_play_duration` — 用户在追剧上的总有效播放时长


### 过滤条件含义

- `is_follow = 1 OR play_episodes >= 3` → 筛选有明确追剧意向的有效观看记录


### 来源表作用

- `dws_user_play_di` — 提供用户每日观看剧集的汇总数据
- `dim_user` — 关联用户的基础属性与画像标签

---

文件：ads/ads_bi_user_follow_up_drama_info.sql
层级：ads


## 最终 SELECT 血缘

**全部来源表**：