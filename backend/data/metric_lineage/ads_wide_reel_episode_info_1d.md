# 来写

## 业务说明

**定义**：统计每日短剧剧集的播放与有效播放指标，用于短剧效果评估。

**使用场景**：内容运营和短剧业务人员使用，用于评估短剧剧集的受欢迎程度和用户观看质量，指导短剧推广和内容优化决策。


### 指标含义

- `play_view` — 短剧剧集的总播放次数。
- `play_user` — 短剧剧集的总播放去重用户数。
- `effected_play_view` — 短剧剧集的有效播放总次数。
- `effected_play_user` — 短剧剧集的有效播放去重用户数。


### 过滤条件含义

- `eff_watch_cnt > 0` → 仅保留观看时长大于等于5秒的有效观看记录


### 来源表作用

- `dwm.dwm_watch_user_reel_cut_1d` — 提供用户观看短剧剧集的每日汇总基础数据

---

文件：ads/ads_wide_reel_episode_info_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm.dwm_watch_user_reel_cut_1d
    过滤条件：dt >= '${date_var}' AND dt <= DATE_ADD('${date_var}', '1', 'DAY') AND MONTH(CAST(dt AS DATE)) = MONTH(CAST('${date_var}' AS DATE)) AND eff_watch_cnt > 0 /* 有效观看次数（观看时长>=5s的次数） */

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `play_view` = `SUM(play_view) AS play_view`
  - `play_user` = `BITMAP_AGG(CASE WHEN tps = 2 THEN user_id ELSE NULL END) AS play_user /* bitmap */`
  - `effected_play_view` = `SUM(effected_play_view) AS effected_play_view`
  - `effected_play_user` = `BITMAP_AGG(CASE WHEN tps = 1 THEN user_id ELSE NULL END) AS effected_play_user /* bitmap */`

**全部来源表**：