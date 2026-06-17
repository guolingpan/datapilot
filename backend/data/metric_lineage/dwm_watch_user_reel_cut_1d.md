# dwm.dwm_watch_user_reel_cut_1d

## 业务说明

**定义**：统计单用户每日观看短视频的聚合行为数据，用于分析用户短视频消费偏好。

**使用场景**：供内容运营和推荐算法团队使用，用于评估短视频内容的吸引力及优化个性化推荐策略。


### 指标含义

- `total_watch_duration` — 用户当日观看短视频的总时长（秒）
- `play_cnt` — 用户当日播放短视频的总次数
- `finish_play_cnt` — 用户当日完整播放短视频的次数


### 过滤条件含义

- `video_type = 'reel_cut'` → 仅筛选短视频类型的播放记录


### 来源表作用

- `dwd_watch_play_log_di` — 提供用户基础的视频播放明细流水数据

---

文件：dwm/dwm_watch_user_reel_cut_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：