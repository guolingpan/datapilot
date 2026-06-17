# dwm.dwm_flow_user_reel_request_1d

## 业务说明

**定义**：每日用户短剧拉取请求汇总表，用于分析用户看剧请求行为。

**使用场景**：产品和运营使用，用于分析用户短剧观看活跃度、请求频次及时间偏好，以优化短剧推荐和播放体验。


### 指标含义

- `show_cnt` — 用户当天请求拉取短剧的总次数
- `fst_watch_tm` — 用户当天首次请求拉取短剧的时间
- `lst_watch_tm` — 用户当天末次请求拉取短剧的时间


### 过滤条件含义

- `a.event_name IN ('reel_request')` → 仅筛选短剧拉取请求事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端用户行为事件明细
- `dim.dim_user_account_view` — 关联获取用户账号及设备基础信息
- `order_info` — 过滤后的短剧拉取请求明细中间表

---

文件：dwm/dwm_flow_user_reel_request_1d.sql
层级：dwm

## CTE 血缘

### CTE: order_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('reel_request')

## 最终 SELECT 血缘

  [MAIN] `order_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, country_code, app_language, app_version, status, short_play_code, episode, scene, from, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20

**输出指标（聚合）**：
  - `show_cnt` = `SUM(1) AS show_cnt`
  - `fst_watch_tm` = `MIN(server_time) AS fst_watch_tm /*  当天首次拉剧时间 */`
  - `lst_watch_tm` = `MAX(server_time) AS lst_watch_tm /* 当天末次拉剧时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | order_info | dim.dim_user_account_view