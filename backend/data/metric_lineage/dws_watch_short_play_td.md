# dws.dws_watch_short_play_td

## 业务说明

**定义**：统计短剧历史至今的累计观看及各集留存用户数。

**使用场景**：短剧运营和内容分析师使用，用于评估短剧整体吸量能力及各集用户流失情况，指导内容优化与采买决策。


### 指标含义

- `watch_unt` — 历史累计观看去重用户数
- `eff_watch_unt` — 历史累计有效观看去重用户数
- `fst_episode_watch_unt` — 历史累计观看第一集的去重用户数
- `fst_eff_episode_watch_unt` — 历史累计有效观看第一集的去重用户数
- `episode_2_watch_unt` — 历史累计观看第二集的去重用户数
- `episode_10_watch_unt` — 历史累计观看第十集的去重用户数
- `episode_20_watch_unt` — 历史累计观看第二十集的去重用户数
- `episode_30_watch_unt` — 历史累计观看第三十集的去重用户数
- `episode_40_watch_unt` — 历史累计观看第四十集的去重用户数
- `episode_50_watch_unt` — 历史累计观看第五十集的去重用户数
- `episode_60_watch_unt` — 历史累计观看第六十集的去重用户数
- `episode_70_watch_unt` — 历史累计观看第七十集的去重用户数
- `episode_80_watch_unt` — 历史累计观看第八十集的去重用户数
- `episode_90_watch_unt` — 历史累计观看第九十集的去重用户数
- `episode_more100_watch_unt` — 历史累计观看第一百集及以上的去重用户数


### 来源表作用

- `dws.dws_watch_short_play` — 提供短剧基础观看数据用于累计计算

---

文件：dws/dws_watch_short_play_td.sql
层级：dws


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：dws.dws_watch_short_play

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `watch_unt` = `BITMAP_UNION(watch_unt) AS watch_unt`
  - `eff_watch_unt` = `BITMAP_UNION(eff_watch_unt) AS eff_watch_unt`
  - `fst_episode_watch_unt` = `BITMAP_UNION(fst_episode_watch_unt) AS fst_episode_watch_unt`
  - `fst_eff_episode_watch_unt` = `BITMAP_UNION(fst_eff_episode_watch_unt) AS fst_eff_episode_watch_unt`
  - `episode_2_watch_unt` = `BITMAP_UNION(episode_2_watch_unt) AS episode_2_watch_unt`
  - `episode_10_watch_unt` = `BITMAP_UNION(episode_10_watch_unt) AS episode_10_watch_unt`
  - `episode_20_watch_unt` = `BITMAP_UNION(episode_20_watch_unt) AS episode_20_watch_unt`
  - `episode_30_watch_unt` = `BITMAP_UNION(episode_30_watch_unt) AS episode_30_watch_unt`
  - `episode_40_watch_unt` = `BITMAP_UNION(episode_40_watch_unt) AS episode_40_watch_unt`
  - `episode_50_watch_unt` = `BITMAP_UNION(episode_50_watch_unt) AS episode_50_watch_unt`
  - `episode_60_watch_unt` = `BITMAP_UNION(episode_60_watch_unt) AS episode_60_watch_unt`
  - `episode_70_watch_unt` = `BITMAP_UNION(episode_70_watch_unt) AS episode_70_watch_unt`
  - `episode_80_watch_unt` = `BITMAP_UNION(episode_80_watch_unt) AS episode_80_watch_unt`
  - `episode_90_watch_unt` = `BITMAP_UNION(episode_90_watch_unt) AS episode_90_watch_unt`
  - `episode_more100_watch_unt` = `BITMAP_UNION(episode_more100_watch_unt) AS episode_more100_watch_unt`
  - `end_episode_watch_unt` = `BITMAP_UNION(end_episode_watch_unt) AS end_episode_watch_unt`
  - `end_eff_episode_watch_unt` = `BITMAP_UNION(end_eff_episode_watch_unt) AS end_eff_episode_watch_unt`
  - `watch_cnt` = `SUM(watch_cnt) AS watch_cnt`
  - `watch_times` = `SUM(watch_times) AS watch_times`
  - `eff_watch_times` = `SUM(eff_watch_times) AS eff_watch_times`

**全部来源表**：