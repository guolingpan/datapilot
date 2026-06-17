# ads.ads_api_user_watch_short_play_all

## 业务说明

**定义**：统计全量用户短剧每日整体播放情况，面向大盘监控场景。

**使用场景**：供运营与管理层使用，用于评估短剧业务的整体用户活跃度及内容消费粘性，辅助制定业务目标。


### 来源表作用

- `dwm.dwm_watch_user_play_time_real_1d` — 提供用户粒度的日累计实际播放时长基础数据

---

文件：ads/ads_api_user_watch_short_play_all.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`
    来源表：dwm.dwm_watch_user_play_time_real_1d
    过滤条件：dt = '${date_var}'

**全部来源表**：