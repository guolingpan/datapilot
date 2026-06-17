# dws.dws_watch_epis_play_time_real_1d

## 业务说明

**定义**：单日剧集粒度的实时播放数据汇总表，用于监控剧集播放表现。

**使用场景**：内容运营和分析师使用，用于实时监控各剧集的播放热度和用户粘性，辅助调整内容推荐和排播策略。


### 指标含义

- `watch_cnt` — 单日总观看次数（累加各用户观看次数）
- `watch_times` — 单日总观看时长（累加各用户观看时长）
- `eff_watch_cnt` — 单日有效观看次数（累加各用户有效观看次数）
- `eff_watch_times` — 单日有效观看时长（累加各用户有效观看时长）
- `watch_unt` — 单日观看总人数（基于用户ID去重统计）
- `eff_watch_unt` — 单日有效观看总人数（产生有效观看的用户去重）
- `fst_tm` — 单日首次被观看的时间点
- `lst_tm` — 单日最后一次被观看的时间点


### 来源表作用

- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户粒度的单日实时播放基础数据

---

文件：dws/dws_watch_epis_play_time_real_1d.sql
层级：dws


## 最终 SELECT 血缘

  [MAIN] `dwm.dwm_watch_user_play_time_real_1d`
    过滤条件：WHERE dt = '${date_var}'

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13

**输出指标（聚合）**：
  - `watch_cnt` = `SUM(watch_cnt) AS watch_cnt`
  - `watch_times` = `SUM(watch_times) AS watch_times`
  - `eff_watch_cnt` = `SUM(eff_watch_cnt) AS eff_watch_cnt`
  - `eff_watch_times` = `SUM(eff_watch_times) AS eff_watch_times`
  - `watch_unt` = `BITMAP_UNION(TO_BITMAP(user_id)) AS watch_unt`
  - `eff_watch_unt` = `BITMAP_UNION(CASE WHEN eff_watch_cnt > 0 THEN TO_BITMAP(user_id) ELSE NULL END) AS eff_watch_unt`
  - `fst_tm` = `MIN(fst_tm) AS fst_tm`
  - `lst_tm` = `MAX(lst_tm) AS lst_tm`

**全部来源表**：dwm.dwm_watch_user_play_time_real_1d