# dwm.dwm_watch_user_playback_progress_track_1d

## 业务说明

**定义**：统计每日用户观看内容的播放进度轨迹汇总

**使用场景**：产品和运营团队用于分析用户观看习惯、视频完播率及流失节点，以优化内容推荐


### 指标含义

- `max_progress` — 用户当日观看达到的最大进度百分比
- `total_duration` — 用户当日累计有效播放总时长


### 来源表作用

- `dwd_watch_play_detail_1d` — 提供用户每日播放行为明细数据

---

文件：dwm/dwm_watch_user_playback_progress_track_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：