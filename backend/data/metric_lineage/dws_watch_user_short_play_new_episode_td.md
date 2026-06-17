# dws.dws_watch_user_short_play_new_episode_td

## 业务说明

**定义**：统计用户观看各短剧的历史最高集数及首末次观看时间，用于追剧进度分析。

**使用场景**：运营和推荐算法团队使用，用于分析用户短剧追剧进度、判断流失节点，支持精准推送和个性化续集推荐。


### 指标含义

- `max_episode` — 用户历史观看到该短剧的最大集数（即最新追剧进度）。
- `fst_tm` — 用户首次观看该短剧的具体时间。
- `lst_tm` — 用户最后一次观看该短剧的具体时间。


### 来源表作用

- `dws.dws_watch_user_short_play_new_episode_td` — 提供截至昨日的用户历史追剧进度数据。
- `dwm.dwm_watch_user_play_time_real_1d` — 提供今日用户观看短剧的增量进度数据。

---

文件：dws/dws_watch_user_short_play_new_episode_td.sql
层级：dws


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：dws.dws_watch_user_short_play_new_episode_td, dwm.dwm_watch_user_play_time_real_1d
    过滤条件：dt = DATE_SUB('${date_var}', '1', DAY) UNION ALL SELECT '${date_var}' AS dt, a.user_id, a.app_language, a.short_play_code, MAX(episode) AS max_episode, MIN(fst_tm) AS fst_tm, MAX(lst_tm) AS lst_tm FRO

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `max_episode` = `MAX(max_episode) AS max_episode`
  - `fst_tm` = `MIN(fst_tm) AS fst_tm`
  - `lst_tm` = `MAX(lst_tm) AS lst_tm`

**全部来源表**：