# dws.dws_watch_epis_playback_progress_track_td

## 业务说明

**定义**：统计短剧各集历史至今的播放进度（如完播、看30%）累计数据。

**使用场景**：运营和内容团队用于分析短剧各集的历史累计留存与弃剧情况，评估剧集质量，优化推广策略。


### 指标含义

- `comp_unt` — 历史至今累计完播用户或设备数（去重）
- `watch_30percent_cnt` — 历史至今累计观看进度达30%的次数


### 来源表作用

- `dws.dws_watch_epis_playback_progress_track_1d` — 提供最新单日的短剧播放进度汇总数据
- `dws.dws_watch_epis_playback_progress_track_td` — 提供历史累计的短剧播放进度基础数据

---

文件：dws/dws_watch_epis_playback_progress_track_td.sql
层级：dws


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dws.dws_watch_epis_playback_progress_track_1d, dws.dws_watch_epis_playback_progress_track_td
    过滤条件：dt = '${date_var}' UNION ALL /* --------------筛选出前天的数据------------------ */ SELECT short_play_code, episode, comp_unt, watch_30percent_cnt FROM dws.dws_watch_epis_playback_progress_track_td WHERE dt =

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `comp_unt` = `BITMAP_UNION(comp_unt) AS comp_unt`
  - `watch_30percent_cnt` = `SUM(watch_30percent_cnt) AS watch_30percent_cnt`

**全部来源表**：