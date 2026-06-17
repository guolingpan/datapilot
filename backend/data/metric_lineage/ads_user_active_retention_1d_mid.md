# ads.ads_user_active_retention_1d_mid

## 业务说明

**定义**：统计过去一年注册用户在当天的活跃留存情况，面向短剧用户留存分析场景。

**使用场景**：运营和投放优化师使用，通过多维度（国家、渠道、短剧等）留存数据，评估获客质量，优化广告投放与短剧运营策略。


### 指标含义

- `retention_user_cnt` — 特定维度下的留存用户数（注册后在当天有启动/互动行为）


### 过滤条件含义

- `a.dt >= DATE_SUB('${date_var}', '365', DAY) AND a.dt < DATE_ADD('${date_var}', '1', 'DAY') AND a.is_app_report = 1` → 限定过去365天内App端上报的注册用户
- `event_name IN ('app_start', 'app_launch', 'interactive')` → 定义活跃行为为启动、唤醒或互动


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供历史注册用户基础信息及多维属性
- `dwm.dwm_user_wide_active_1d` — 提供当日用户活跃行为明细用于匹配留存
- `dim.dim_short_play_info_view` — 补充短剧类型等维度信息
- `a1` — 计算基础留存明细的中间结果

---

文件：ads/ads_user_active_retention_1d_mid.sql
层级：ads

## CTE 血缘

### CTE: a1

  [MAIN] `ads.ads_wide_user_create_v3_1d`  别名 `a`
    用到字段：dt, country_code, platform, app_language, app_version, channel, short_play_code, short_play_name, campaign_id, campaign_name, optimizer, optimizer_group_id, invest, is_subscription, is_order, user_id, match_id, is_app_report, os_version, event_name
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '365', DAY) AND a.dt < DATE_ADD('${date_var}', '1', 'DAY') AND a.is_app_report = 1

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, user_id, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('app_start', 'app_launch', 'interactive')

## 最终 SELECT 血缘

  [MAIN] `a1`
    用到字段：reg_date, retention_day, country_code, platform, os_version, app_language, app_version, channel, short_play_code, short_play_name, campaign_id, campaign_name, optimizer, optimizer_set_id, invest, is_subscription, is_inapp, retention_user_cnt

  [LEFT] 内联子查询 `a2`
    来源表：a1

  [LEFT] `dim.dim_short_play_info_view`  别名 `a3`
    用到字段：short_play_type, short_play_code
    JOIN ON：a1.short_play_code = a3.short_play_code

**全部来源表**：ads.ads_wide_user_create_v3_1d | dwm.dwm_user_wide_active_1d | a1 | dim.dim_short_play_info_view