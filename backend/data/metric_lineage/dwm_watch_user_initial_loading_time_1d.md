# dwm.dwm_watch_user_initial_loading_time_1d

## 业务说明

**定义**：统计用户每日App初始加载次数及首次/末次加载时间，用于监控App启动性能。

**使用场景**：研发和产品团队使用，用于监控和评估App初始加载性能，辅助优化启动速度和排查加载异常问题。


### 指标含义

- `load_cnt` — 用户当天的初始加载总次数
- `fst_watch_tm` — 用户当天首次发生初始加载的服务器时间
- `lst_watch_tm` — 用户当天最后一次发生初始加载的服务器时间


### 过滤条件含义

- `a.event_name = 'initial_loading_time'` → 仅筛选App初始加载事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端初始加载事件的底层明细数据
- `dim.dim_user_account_view` — 关联获取用户的设备及基础属性信息
- `order_info` — 过滤出的当日初始加载事件中间结果

---

文件：dwm/dwm_watch_user_initial_loading_time_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'initial_loading_time'

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, short_play_code, time, play_direction, scene, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19

**输出指标（聚合）**：
  - `load_cnt` = `SUM(1) AS load_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次会话时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次会话时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view