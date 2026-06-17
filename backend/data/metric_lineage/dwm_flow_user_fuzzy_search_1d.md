# dwm.dwm_flow_user_fuzzy_search_1d

## 业务说明

**定义**：统计每日用户模糊搜索的曝光与点击数据，用于搜索转化分析。

**使用场景**：产品经理和分析师使用，用于评估模糊搜索的点击转化率，优化搜索推荐算法与用户体验。


### 指标含义

- `display_cnt` — 用户当日模糊搜索结果的曝光总次数
- `click_cnt` — 用户当日模糊搜索结果的点击总次数


### 过滤条件含义

- `event_name IN ('fuzzy_search_display', 'fuzzy_search_click')` → 仅筛选模糊搜索的曝光与点击事件
- `NOT user_id IS NULL` → 排除无用户ID的匿名访问数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端基础埋点事件的明细数据

---

文件：dwm/dwm_flow_user_fuzzy_search_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('fuzzy_search_display', 'fuzzy_search_click') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view