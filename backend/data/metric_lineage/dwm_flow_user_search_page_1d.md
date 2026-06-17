# dwm.dwm_flow_user_search_page_1d

## 业务说明

**定义**：统计用户每日搜索页面行为数据，用于搜索功能活跃度与转化分析。

**使用场景**：产品经理和数据分析师。用于评估搜索页面曝光点击转化率，分析用户搜索习惯，优化搜索策略及产品体验。


### 过滤条件含义

- `event_name IN ('search_click', 'search_page_show', 'search_history_show', 'search_all_show', 'search_page_click', 'search_history_click', 'search_all_click', 'search_content')` → 筛选搜索页面的各类曝光与点击事件
- `NOT user_id IS NULL` → 剔除缺失用户ID的无效数据


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端用户行为事件的底层明细数据

---

文件：dwm/dwm_flow_user_search_page_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('search_click', 'search_page_show', 'search_history_show', 'search_all_show', 'search_page_click', 'search_history_click', 'search_all_click', 'search_content') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view