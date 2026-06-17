# ads.ads_inte_user_active_retention_1d_mid2

## 业务说明

**定义**：统计国际化业务近180天用户的每日活跃留存情况，用于留存率分析。

**使用场景**：运营和投放团队使用，用于评估各渠道、短剧、App版本的用户粘性，辅助优化投放策略和产品体验。


### 指标含义

- `retention_user_unt` — 留存用户数，即历史活跃用户在当天再次活跃的人数


### 过滤条件含义

- `event_name IN ('app_start', 'app_launch', 'interactive')` → 定义活跃行为：App启动或产生互动
- `a.dt >= DATE_SUB('${date_var}', '180', DAY) AND a.dt < DATE_ADD('${date_var}', '1', 'DAY')` → 限定分析过去180天内的历史活跃用户


### 来源表作用

- `ads.ads_inte_user_active_retention_1d_mid1` — 提供历史活跃用户的多维属性及基础数据
- `dwm.dwm_user_wide_active_1d` — 提供用户当天的实际活跃行为明细
- `a1` — 关联历史与当日活跃，计算留存的基础集

---

文件：ads/ads_inte_user_active_retention_1d_mid2.sql
层级：ads

## CTE 血缘

### CTE: a1

  [MAIN] `ads.ads_inte_user_active_retention_1d_mid1`  别名 `a`
    用到字段：dt, country_code, platform, app_language, app_version, campaign_id, campaign_name, short_play_code, short_play_name, channel, invest, optimizer, optimizer_group_id, user_id, event_name
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '180', DAY) AND a.dt < DATE_ADD('${date_var}', '1', 'DAY')

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, user_id, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive')

## 最终 SELECT 血缘

  [MAIN] `a1`
    用到字段：active_dt, retention_day, country_code, platform, app_language, app_version, campaign_id, campaign_name, short_play_code, short_play_name, channel, invest, optimizer, optimizer_set_id, retention_user_unt

  [LEFT] 内联子查询 `a2`
    来源表：a1

**全部来源表**：ads.ads_inte_user_active_retention_1d_mid1 | dwm.dwm_user_wide_active_1d | a1