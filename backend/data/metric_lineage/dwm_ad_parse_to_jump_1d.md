# dwm.dwm_ad_parse_to_jump_1d

## 业务说明

**定义**：每日广告解析跳转（弹窗）事件的多维度汇总表。

**使用场景**：广告运营和产品经理使用，用于分析广告弹窗触发频次与时长，优化广告跳转策略及用户体验。


### 指标含义

- `duration` — 广告解析或弹窗的总停留时长
- `jump_cnt` — 广告解析跳转（弹窗）的总触发次数
- `fst_tm` — 用户当天首次触发广告弹窗的时间
- `lst_tm` — 用户当天最后一次触发广告弹窗的时间


### 过滤条件含义

- `WHERE a.dt = '${date_var}' AND a.event_name = 'parse_to_jump'` → 筛选广告解析到跳转（弹窗）事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端广告跳转事件的基础明细数据
- `ad_info` — 过滤后的广告跳转事件中间结果
- `dim.dim_user_account_view` — 补充触发事件的用户的账户维度信息

---

文件：dwm/dwm_ad_parse_to_jump_1d.sql
层级：dwm

## CTE 血缘

### CTE: ad_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'parse_to_jump'

## 最终 SELECT 血缘

  [MAIN] `ad_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, short_play_code, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16

**输出指标（聚合）**：
  - `duration` = `SUM(duration) AS duration`
  - `jump_cnt` = `COUNT(*) AS jump_cnt`
  - `fst_tm` = `MIN(server_time) AS fst_tm /*  当天首次弹窗时间 */`
  - `lst_tm` = `MAX(server_time) AS lst_tm /* 当天末次弹窗时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | ad_info | dim.dim_user_account_view