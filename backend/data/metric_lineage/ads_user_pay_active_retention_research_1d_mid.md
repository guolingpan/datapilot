# ads.ads_user_pay_active_retention_research_1d_mid

## 业务说明

**定义**：统计过去一年注册用户的付费及活跃留存情况，用于用户留存分析。

**使用场景**：运营与分析师用于追踪不同渠道、短剧及广告计划带来的用户活跃与付费留存，以优化投放策略。


### 指标含义

- `retention_user_cnt` — 特定留存天数下的活跃或付费留存用户总数


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选支付成功或已完成的有效订单
- `status IN (1, 2, 5)` → 筛选处于生效或有效状态的订阅记录


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供用户注册基础信息及渠道广告归因维度
- `dwm.dwm_user_wide_event_all_1d` — 提供用户每日活跃事件，用于判断活跃留存
- `dwm.dwm_trade_user_order_research_view` — 提供用户内购订单数据，用于判断付费状态
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅数据，用于判断订阅付费状态

---

文件：ads/ads_user_pay_active_retention_research_1d_mid.sql
层级：ads

## CTE 血缘

### CTE: a1

  [MAIN] `ads.ads_wide_user_create_v3_1d`  别名 `a`
    用到字段：dt, country_code, platform, app_language, app_version, channel, short_play_code, short_play_name, campaign_id, campaign_name, optimizer, optimizer_group_id, invest, is_subscription, is_order, user_id, match_id, os_version, order_status, status
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '365', DAY) AND a.dt < DATE_ADD('${date_var}', '1', 'DAY')

  [MAIN] `dwm.dwm_user_wide_event_all_1d`
    用到字段：dt, user_id
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_trade_user_order_research_view`
    用到字段：dt, user_id, order_status
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '365', DAY) AND dt < DATE_ADD('${date_var}', '1', 'DAY') AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, status
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '365', DAY) AND dt < DATE_ADD('${date_var}', '1', 'DAY') AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] `a1`
    用到字段：reg_date, retention_day, country_code, platform, os_version, app_language, app_version, channel, short_play_code, short_play_name, campaign_id, campaign_name, optimizer, optimizer_set_id, invest, is_subscription, is_inapp, retention_user_cnt

  [LEFT] 内联子查询 `a2`
    来源表：a1

**全部来源表**：ads.ads_wide_user_create_v3_1d | dwm.dwm_user_wide_event_all_1d | dwm.dwm_trade_user_order_research_view | dwm.dwm_trade_user_subscribe_1d | a1