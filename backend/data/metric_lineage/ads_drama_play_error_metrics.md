# ads.ads_drama_play_error_metrics

## 业务说明

**定义**：统计各平台短剧播放失败的错误指标，用于监控播放异常情况。

**使用场景**：研发与运维团队使用，用于监控短剧播放稳定性，定位高频错误码及受影响用户，指导故障排查与技术优化。


### 指标含义

- `play_fail_count` — 短剧播放失败的总次数（按错误码等维度聚合）
- `play_fail_user` — 短剧播放失败的触发用户数（按维度去重统计）


### 过滤条件含义

- `WHERE dt = '${date_var}' AND event_name = 'reel_play_fail'` → 筛选指定日期的短剧播放失败事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端基础埋点明细数据
- `fail` — 过滤并聚合播放失败事件的基础指标
- `dim.dim_short_play_id_info` — 关联获取短剧的内部ID等维度信息

---

文件：ads/ads_drama_play_error_metrics.sql
层级：ads

## CTE 血缘

### CTE: fail

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：platform, server_time, event_extra, event_id, user_id, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'reel_play_fail'

## 最终 SELECT 血缘

  [MAIN] `fail`  别名 `a`
    用到字段：hours, platform, error_code, play_fail_count, play_fail_user, short_play_code

  [LEFT] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：short_play_id, short_play_code
    JOIN ON：a.short_play_code = b.short_play_code

**全部来源表**：dwd.dwd_flow_app_event_all_view | fail | dim.dim_short_play_id_info