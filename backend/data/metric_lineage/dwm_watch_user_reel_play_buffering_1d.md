# dwm.dwm_watch_user_reel_play_buffering_1d

## 业务说明

**定义**：统计单日用户观看短剧的卡顿缓冲次数及时间，用于评估播放体验。

**使用场景**：产品和研发团队使用。用于监控短剧播放卡顿情况，评估不同版本或地区的播放流畅度，以优化播放体验。


### 指标含义

- `load_cnt` — 单日短剧播放卡顿缓冲的总次数
- `fst_watch_tm` — 用户当天首次发生卡顿缓冲的服务器时间
- `lst_watch_tm` — 用户当天末次发生卡顿缓冲的服务器时间


### 过滤条件含义

- `a.event_name = 'reel_play_buffering'` → 仅筛选短剧播放缓冲（卡顿）事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户播放缓冲的底层行为事件明细
- `dim.dim_user_account_view` — 关联获取用户的账号、设备及注册等基础属性

---

文件：dwm/dwm_watch_user_reel_play_buffering_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'reel_play_buffering'

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, short_play_code, play_direction, scene, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18

**输出指标（聚合）**：
  - `load_cnt` = `SUM(1) AS load_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次会话时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次会话时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view