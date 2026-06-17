# dwm.dwm_user_not_permission_success_1d

## 业务说明

**定义**：统计每日用户无权限弹窗的触发情况，用于分析权限管控拦截场景。

**使用场景**：产品和运营人员使用。用于监控无权限弹窗的触发频次与影响用户规模，以优化权限管控策略和用户体验。


### 指标含义

- `open_cnt` — 当天触发无权限弹窗的总次数
- `fst_tm` — 当天首次触发无权限弹窗的服务器时间
- `lst_tm` — 当天末次触发无权限弹窗的服务器时间


### 过滤条件含义

- `WHERE a.dt = '${date_var}' AND a.event_name = 'not_permission_success'` → 筛选无权限弹窗成功触发的事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端用户行为事件明细
- `ad_info` — 无权限弹窗事件的中间过滤结果
- `dim.dim_user_account_view` — 关联获取用户账号的基础属性信息

---

文件：dwm/dwm_user_not_permission_success_1d.sql
层级：dwm

## CTE 血缘

### CTE: ad_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'not_permission_success'

## 最终 SELECT 血缘

  [MAIN] `ad_info`  别名 `a`
    用到字段：dt, user_id, platform, os_version, sys_language, app_language, country_code, app_version, scene, event_id, event_name, server_time, event_extra

  [INNER] `dim.dim_user_account_view`  别名 `b`
    用到字段：create_time, device_id, country_code, platform, short_play_id, user_id
    JOIN ON：a.user_id = b.user_id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16

**输出指标（聚合）**：
  - `open_cnt` = `SUM(1) AS open_cnt`
  - `fst_tm` = `MIN(server_time) AS fst_tm /*  当天首次弹窗时间 */`
  - `lst_tm` = `MAX(server_time) AS lst_tm /* 当天末次弹窗时间 */`

**全部来源表**：dwd.dwd_flow_app_event_all_view | ad_info | dim.dim_user_account_view