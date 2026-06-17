# ads.ads_drama_play_metrics

## 业务说明

**定义**：统计短剧分小时、分平台的播放与失败指标，用于监控播放质量。

**使用场景**：产品运营与技术研发使用，用于监控短剧播放健康度，分析播放失败情况，及时发现故障并优化用户体验。


### 指标含义

- `start_play_count` — 触发进入短剧播放事件的总次数
- `start_play_user` — 触发进入短剧播放事件的去重用户数
- `play_fail_count` — 触发短剧播放失败事件的总次数
- `play_fail_user` — 触发短剧播放失败事件的去重用户数


### 过滤条件含义

- `WHERE dt = '${date_var}' AND event_name = 'enter_reel_play'` → 筛选进入短剧播放的用户行为事件
- `WHERE dt = '${date_var}' AND event_name = 'reel_play_fail'` → 筛选短剧播放失败的用户行为事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端用户行为事件明细数据
- `dim.dim_short_play_id_info` — 补充短剧ID等基础维度信息
- `play` — 统计短剧开始播放的基础指标
- `fail` — 统计短剧播放失败的基础指标
- `metric` — 汇总关联播放与失败的各项指标

---

文件：ads/ads_drama_play_metrics.sql
层级：ads

## CTE 血缘

### CTE: play

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：platform, server_time, event_extra, event_id, user_id, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'enter_reel_play'

### CTE: fail

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：platform, server_time, event_extra, event_id, user_id, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'reel_play_fail'

### CTE: metric

  [MAIN] `play`  别名 `a`
    用到字段：start_play_count, start_play_user, hours, platform, short_play_code

  [MAIN] `fail`  别名 `b`
    用到字段：play_fail_count, play_fail_user, hours, platform, short_play_code

## 最终 SELECT 血缘

  [MAIN] `metric`  别名 `a`
    用到字段：hours, platform, play_fail_count, start_play_count, play_fail_user, start_play_user, short_play_code

  [LEFT] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：short_play_id, short_play_code, play_fail_count, play_fail_user, hours, platform
    JOIN ON：a.short_play_code = b.short_play_code

**全部来源表**：dwd.dwd_flow_app_event_all_view | play | fail | metric | dim.dim_short_play_id_info