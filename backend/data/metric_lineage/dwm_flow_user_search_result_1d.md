# dwm.dwm_flow_user_search_result_1d

## 业务说明

**定义**：统计每日用户搜索结果的曝光与点击汇总，用于搜索转化效果分析。

**使用场景**：产品经理和分析师使用，用于评估搜索结果的点击转化率及算法准确性，辅助优化搜索排序策略。


### 指标含义

- `search_result_show_cnt` — 每日用户搜索结果页的曝光次数汇总
- `search_result_click_cnt` — 每日用户搜索结果页的点击次数汇总


### 过滤条件含义

- `event_name IN ('search_result_show', 'search_result_click') AND NOT user_id IS NULL` → 仅保留已知用户的搜索结果曝光与点击事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供APP端用户的全量行为事件明细数据

---

文件：dwm/dwm_flow_user_search_result_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('search_result_show', 'search_result_click') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view