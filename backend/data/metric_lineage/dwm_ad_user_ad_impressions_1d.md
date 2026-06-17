# dwm.dwm_ad_user_ad_impressions_1d

## 业务说明

**定义**：每日用户维度的广告曝光汇总表，用于分析用户广告展示情况。

**使用场景**：商业化团队使用，用于评估广告触达情况、分析用户广告疲劳度，以优化广告展示策略和提升变现效率。


### 指标含义

- `impression_cnt` — 统计单用户每日的广告曝光总次数


### 过滤条件含义

- `event_name = 'ad_impressions' AND NOT user_id IS NULL` → 筛选明确用户的广告曝光事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App端行为事件的底层明细数据

---

文件：dwm/dwm_ad_user_ad_impressions_1d.sql
层级：dwm

## CTE 血缘

### CTE: a

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'ad_impressions' AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view