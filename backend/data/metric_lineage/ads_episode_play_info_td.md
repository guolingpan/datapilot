# ads.ads_episode_play_info_td

## 业务说明

**定义**：统计短剧各集历史至今的累计播放量与播放人数，用于效果分析。

**使用场景**：运营与内容团队使用。分析各集累计播放量与有效播放人数，评估短剧热度，辅助内容采购与投流推广决策。


### 指标含义

- `play_view` — 历史至今累计播放次数（累加求和）
- `play_user` — 历史至今累计播放去重用户数（BITMAP去重）
- `effected_play_view` — 历史至今累计有效播放次数（累加求和）
- `effected_play_user` — 历史至今累计有效播放去重用户数（BITMAP去重）


### 来源表作用

- `ads.ads_wide_reel_episode_info_1d` — 提供短剧各集当日新增播放与用户数据
- `ads.ads_episode_play_info_td` — 提供短剧各集截至前一日的历史累计数据

---

文件：ads/ads_episode_play_info_td.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：ads.ads_wide_reel_episode_info_1d, ads.ads_episode_play_info_td
    过滤条件：dt = '${date_var}' UNION ALL /*   查询td表中前天的数据----- */ SELECT reel_id, episode, play_view, play_user, effected_play_view, effected_play_user FROM ads.ads_episode_play_info_td WHERE dt = DATE_SUB('${dat

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `play_view` = `SUM(play_view) AS play_view`
  - `play_user` = `BITMAP_UNION(play_user) AS play_user`
  - `effected_play_view` = `SUM(effected_play_view) AS effected_play_view`
  - `effected_play_user` = `BITMAP_UNION(effected_play_user) AS effected_play_user`

**全部来源表**：