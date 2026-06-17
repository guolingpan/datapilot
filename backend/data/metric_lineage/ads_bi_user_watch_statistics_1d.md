# ads.ads_bi_user_watch_statistics_1d

## 业务说明

**定义**：统计每日用户的有效观看行为，面向内容消费活跃度分析场景。

**使用场景**：运营和产品团队使用，用于评估内容吸引力与用户粘性，辅助制定内容推荐与促活策略。


### 指标含义

- `watch_user_cnt` — 产生有效观看行为的独立用户总数
- `total_play_time` — 所有有效观看用户的总播放时长
- `avg_play_time` — 平均每位有效观看用户的播放时长


### 过滤条件含义

- `dt <= '${date_var}' AND eff_watch_cnt > 0` → 仅统计产生过有效观看行为的用户


### 来源表作用

- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户每日真实播放时长与观看汇总

---

文件：ads/ads_bi_user_watch_statistics_1d.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwm.dwm_watch_user_play_time_real_1d
    过滤条件：dt <= '${date_var}' AND eff_watch_cnt > 0

**全部来源表**：