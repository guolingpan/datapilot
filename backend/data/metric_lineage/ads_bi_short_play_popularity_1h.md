# ads.ads_bi_short_play_popularity_1h

## 业务说明

**定义**：统计短剧小时级别的热度指标，用于BI看板展示短剧实时热度趋势

**使用场景**：内容运营和投放团队使用，监控短剧上线后的小时级表现，辅助调整买量策略


### 指标含义

- `play_vv` — 短剧在当前小时内的总播放次数
- `play_uv` — 短剧在当前小时内的去重观看人数
- `popularity_score` — 基于播放和互动加权计算的小时热度分


### 过滤条件含义

- `is_valid = 1` → 仅统计有效播放和互动行为


### 来源表作用

- `dwm_short_play_action_1h` — 提供短剧播放与互动的小时级汇总数据

---

文件：ads/ads_bi_short_play_popularity_1h.sql
层级：ads


## 最终 SELECT 血缘

**全部来源表**：