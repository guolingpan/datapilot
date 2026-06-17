# dwm.dwm_watch_user_reel_play_1d

## 业务说明

**定义**：统计用户维度的短视频（Reel）单日播放行为汇总数据。

**使用场景**：供内容运营和推荐算法团队使用，用于分析用户短视频消费偏好及活跃度。


### 指标含义

- `play_cnt` — 用户当日播放短视频的总次数
- `total_play_duration` — 用户当日观看短视频的累计总时长（秒）
- `finish_play_cnt` — 用户当日完整播放短视频的次数


### 过滤条件含义

- `play_duration > 0` → 剔除无效播放（播放时长为0的记录）


### 来源表作用

- `dwd_watch_reel_play_di` — 提供短视频播放的底层明细事件数据

---

文件：dwm/dwm_watch_user_reel_play_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：