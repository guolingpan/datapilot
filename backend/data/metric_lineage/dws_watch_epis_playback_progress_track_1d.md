# dws.dws_watch_epis_playback_progress_track_1d

## 业务说明

**定义**：统计每日剧集播放进度（如完播、有效播放）的汇总数据。

**使用场景**：内容运营和产品经理使用，用于评估剧集内容吸引力、Feed流分发效果及用户观看质量。


### 指标含义

- `comp_unt` — 完播用户数：观看进度达到100%的去重用户数。
- `watch_30percent_cnt` — 有效播放次数：Feed流中观看进度超30%的总次数。


### 来源表作用

- `dwm.dwm_watch_user_playback_progress_track_1d` — 提供用户粒度的每日播放进度基础汇总数据。

---

文件：dws/dws_watch_epis_playback_progress_track_1d.sql
层级：dws


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm.dwm_watch_user_playback_progress_track_1d
    过滤条件：dt >= '${date_var}' AND dt <= DATE_ADD('${date_var}', '1', 'DAY') AND MONTH(CAST(dt AS DATE)) = MONTH(CAST('${date_var}' AS DATE)) /* and short_play_code

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `comp_unt` = `BITMAP_AGG(CASE WHEN watch_100percent_cnt > 0 THEN user_id ELSE NULL END) AS comp_unt /* 观看100%的用户数 */`
  - `watch_30percent_cnt` = `SUM(cns_feed_effect) AS watch_30percent_cnt /* Feed流有效播放次数 观看进度30%以上的次数-------------- */`

**全部来源表**：