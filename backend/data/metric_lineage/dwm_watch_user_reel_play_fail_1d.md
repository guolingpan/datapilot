# dwm.dwm_watch_user_reel_play_fail_1d

## 业务说明

**定义**：统计每日用户观看短剧播放失败的汇总情况，用于监控播放异常。

**使用场景**：研发与产品团队使用，用于监控短剧播放异常，定位高频错误码及受影响用户，优化播放体验。


### 指标含义

- `err_cnt` — 用户当日短剧播放失败的总次数
- `fst_watch_tm` — 用户当日首次发生播放失败的时间
- `lst_watch_tm` — 用户当日末次发生播放失败的时间


### 过滤条件含义

- `WHERE a.dt = '${date_var}' AND a.event_name = 'reel_play_fail'` → 筛选当日短剧播放失败事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端播放失败事件的基础流水数据
- `order_info` — 过滤后的当日播放失败事件明细中间结果
- `dim.dim_user_account_view` — 提供发生异常的用户的账户维度信息

---

文件：dwm/dwm_watch_user_reel_play_fail_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'reel_play_fail'

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, short_play_code, play_direction, scene, episode_id, errorCode, episode, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20 / 21

**输出指标（聚合）**：
  - `err_cnt` = `SUM(1) AS err_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次会话时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次会话时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view