# ads.ads_personalize_content_meta_1d_bak

## 业务说明

**定义**：统计每日个性化内容中短剧的观看与完播去重数量，用于内容效果分析。

**使用场景**：内容运营与推荐算法团队使用，用于评估短剧吸引力及完播情况，从而优化个性化推荐策略。


### 指标含义

- `watch_short_play_code` — 观看短剧去重数（基于短剧编码计算去重观看量）
- `watch_finish_short_play_code` — 完播短剧去重数（基于短剧编码计算去重完播量）


### 来源表作用

- `h` — 提供短剧观看与完播的基础明细或汇总数据

---

文件：ads/ads_personalize_content_meta_1d_bak.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `h`

**输出指标（聚合）**：
  - `watch_short_play_code` = `BITMAP_COUNT(watch_short_play_code) AS watch_short_play_code`
  - `watch_finish_short_play_code` = `BITMAP_COUNT(watch_finish_short_play_code) AS watch_finish_short_play_code`

**全部来源表**：