# dwm.dwm_ad_start_to_parse_1d

## 业务说明

**定义**：每日用户维度的广告弹窗解析事件汇总，用于分析广告加载性能。

**使用场景**：广告或产品运营使用，用于评估广告解析耗时、监控用户弹窗频次，从而优化广告加载体验与转化策略。


### 指标含义

- `duration` — 用户当天广告解析（或弹窗）的总耗时
- `jump_cnt` — 用户当天触发广告解析（或弹窗）的总次数
- `fst_tm` — 用户当天首次触发广告弹窗的服务器时间
- `lst_tm` — 用户当天最后一次触发广告弹窗的服务器时间


### 过滤条件含义

- `WHERE a.dt = '${date_var}' AND a.event_name = 'start_to_parse'` → 仅筛选广告开始解析(弹窗)事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供应用内用户行为事件明细
- `ad_info` — 过滤出的广告解析事件基础数据
- `dim.dim_user_account_view` — 关联获取用户账户基础属性维度

---

文件：dwm/dwm_ad_start_to_parse_1d.sql
层级：dwm

## CTE 血缘

### CTE: ad_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'start_to_parse'

## 最终 SELECT 血缘

  [MAIN] `ad_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, short_play_code, status, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17

**输出指标（聚合）**：
  - `duration` = `SUM(duration) AS duration`
  - `jump_cnt` = `COUNT(*) AS jump_cnt`
  - `fst_tm` = `MIN(server_time) AS fst_tm /*  当天首次弹窗时间 */`
  - `lst_tm` = `MAX(server_time) AS lst_tm /* 当天末次弹窗时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | ad_info | dim.dim_user_account_view