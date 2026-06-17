# dwm.dwm_user_system_not_permission_show_1d

## 业务说明

**定义**：统计每日用户系统无权限弹窗展示情况，用于优化权限引导策略。

**使用场景**：产品和运营人员使用，评估系统无权限弹窗的触发频率与打扰程度，以优化权限请求时机，提升用户授权率。


### 指标含义

- `open_cnt` — 当日系统无权限弹窗的展示总次数
- `fst_tm` — 当日首次触发无权限弹窗的服务器时间
- `lst_tm` — 当日末次触发无权限弹窗的服务器时间


### 过滤条件含义

- `WHERE a.dt = '${date_var}' AND a.event_name = 'system_not_permission_show'` → 筛选系统无权限弹窗展示事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户行为事件明细及弹窗触发时间
- `dim.dim_user_account_view` — 关联获取用户的账号及设备基础属性信息
- `ad_info` — 过滤后的无权限弹窗事件中间数据集

---

文件：dwm/dwm_user_system_not_permission_show_1d.sql
层级：dwm

## CTE 血缘

### CTE: ad_info

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, event_name, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name = 'system_not_permission_show'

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