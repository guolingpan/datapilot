# ads.ads_user_event_active_retention_1d_mid

## 业务说明

**定义**：统计近一年新增用户在当天的活跃留存人数，用于多维度留存分析。

**使用场景**：运营与投放团队使用，通过多维度（渠道、短剧、广告等）分析用户留存情况，评估获客质量并优化投放策略。


### 指标含义

- `retention_user_cnt` — 特定注册日期的用户在当天有活跃事件的去重留存人数


### 过滤条件含义

- `WHERE a.dt >= DATE_SUB('${date_var}', '365', DAY) AND a.dt < DATE_ADD('${date_var}', '1', 'DAY')` → 限定分析过去365天内注册的新增用户


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供新增用户基础属性及买量维度信息
- `dwm.dwm_user_wide_event_all_1d` — 提供用户当天活跃记录，用于判断是否留存
- `a1` — 关联新增与活跃数据，生成留存计算基础明细

---

文件：ads/ads_user_event_active_retention_1d_mid.sql
层级：ads

## CTE 血缘

### CTE: a1

  [MAIN] `ads.ads_wide_user_create_v3_1d`  别名 `a`
    用到字段：dt, country_code, platform, app_language, app_version, channel, short_play_code, short_play_name, campaign_id, campaign_name, optimizer, optimizer_group_id, invest, is_subscription, is_order, user_id, match_id, os_version
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '365', DAY) AND a.dt < DATE_ADD('${date_var}', '1', 'DAY')

  [MAIN] `dwm.dwm_user_wide_event_all_1d`
    用到字段：dt, user_id
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `a1`
    用到字段：reg_date, retention_day, country_code, platform, os_version, app_language, app_version, channel, short_play_code, short_play_name, campaign_id, campaign_name, optimizer, optimizer_set_id, invest, is_subscription, is_inapp, retention_user_cnt

  [LEFT] 内联子查询 `a2`
    来源表：a1

**全部来源表**：ads.ads_wide_user_create_v3_1d | dwm.dwm_user_wide_event_all_1d | a1