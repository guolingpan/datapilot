# ads.ads_wide_short_play_trailer_info_1d

## 业务说明

**定义**：每日短剧预告片播放统计，用于分析预告片播放量及观看留存表现。

**使用场景**：内容运营团队使用。通过分析预告片播放量及30%观看留存，评估预告片质量，优化短剧宣发策略与引流效果。


### 指标含义

- `watch_cnt` — 预告片总播放次数，按日汇总用户的播放行为。
- `watch_30percent_cnt` — 预告片观看进度达到30%的次数，衡量有效观看。


### 过滤条件含义

- `type = 'trailer'` → 仅筛选内容类型为预告片的播放记录。


### 来源表作用

- `dwm.dwm_watch_user_playback_progress_track_1d` — 提供用户每日观看进度及播放次数明细。
- `dim.dim_short_play_trailer_info_view` — 提供短剧与预告片的关联基础信息。

---

文件：ads/ads_wide_short_play_trailer_info_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm.dwm_watch_user_playback_progress_track_1d
    过滤条件：dt = '${date_var}' AND type = 'trailer'

  [INNER] `dim.dim_short_play_trailer_info_view`  别名 `b`
    用到字段：short_play_id, trailer_id
    JOIN ON：a.short_play_code = b.trailer_id

**分组维度**：1 / 2 / 3

**输出指标（聚合）**：
  - `watch_cnt` = `SUM(a.watch_cnt) AS watch_cnt`
  - `watch_30percent_cnt` = `SUM(a.watch_30percent_cnt) AS watch_30percent_cnt`

**全部来源表**：dim.dim_short_play_trailer_info_view