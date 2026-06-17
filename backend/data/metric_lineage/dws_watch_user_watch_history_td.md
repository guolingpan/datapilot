# dws.dws_watch_user_watch_history_td

## 业务说明

**定义**：统计截至当日用户的累计观看历史，面向用户画像与行为分析场景。

**使用场景**：运营与算法团队使用，用于分析用户长期观看偏好、评估活跃度，并辅助个性化内容推荐。


### 指标含义

- `total_watch_duration` — 用户历史累计观看总时长（秒）
- `total_watch_days` — 用户历史累计有观看行为的总天数
- `total_video_count` — 用户历史累计观看的视频总数量


### 过滤条件含义

- `play_duration > 0` → 剔除播放时长为0的无效播放记录


### 来源表作用

- `dwd_watch_play_log_di` — 提供每日用户基础播放行为明细
- `dws_watch_user_watch_history_td` — 提供T-1日历史累计状态用于累加

---

文件：dws/dws_watch_user_watch_history_td.sql
层级：dws


## 最终 SELECT 血缘

**全部来源表**：