# ads.ads_wide_user_create_v5_1d

## 业务说明

**定义**：每日新增用户宽表，整合广告归因、注册活跃及首日交易订阅数据。

**使用场景**：供运营和投放团队分析各渠道新增用户质量、首日转化率及短剧受众特征，优化投放策略。


### 过滤条件含义

- `is_valid_report_v5 = 1` → 筛选v5版本的有效广告归因数据
- `order_status = 2` → 筛选已支付成功的有效订单
- `status = 1` → 筛选处于生效状态的订阅记录
- `event_name = 'register' AND NOT user_id IS NULL` → 筛选有明确用户ID的注册事件
- `create_time >= '${date_var}' AND create_time < DATE_ADD('${date_var}', '1', 'DAY')` → 筛选统计日期当天创建的新增用户


### 来源表作用

- `dim.dim_user_account_view` — 提供基础用户账户及创建时间信息
- `dwd.dwd_ad_bs_ad_match_view` — 提供用户的广告归因明细数据
- `dwm.dwm_trade_user_order_1d` — 提供用户首日购买订单的交易数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户首日订阅状态数据
- `dwd.dwd_flow_app_event_all_view` — 提供用户注册时的设备及环境信息
- `dwm.dwm_user_wide_active_1d` — 提供用户首日活跃的设备及版本信息
- `dim.dim_short_play_id_info` — 提供归因对应的短剧维度信息
- `dim.dim_mg_optimizer_view` — 提供广告投放优化师维度信息

---

文件：ads/ads_wide_user_create_v5_1d.sql
层级：ads

## CTE 血缘

### CTE: ad

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, platform, create_time, device_id, user_id, dt, campaign_id, cp_campaign_name, cp_short_play_code, cp_channel, cp_invest, cp_optimizer, cp_account_id, rn, is_valid_report_v5

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `ad`
    用到字段：dt, user_id, campaign_id, cp_campaign_name, cp_short_play_code, cp_channel, cp_invest, cp_optimizer, cp_account_id, is_valid_report_v5, create_time
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v5 = 1

### CTE: order_info

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status = 2

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, status
    过滤条件：WHERE dt = '${date_var}' AND status = 1

### CTE: register

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, server_time, os_version, app_language, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'register' AND NOT user_id IS NULL

### CTE: active

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, user_id, os_version, app_version, app_language, fst_tm
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `acc`
    来源表：dim.dim_user_account_view
    过滤条件：create_time >= '${date_var}' AND create_time < DATE_ADD('${date_var}', '1', 'DAY')

  [LEFT] `ad`
    用到字段：campaign_id, campaign_name, short_play_code, channel, invest, optimizer, account_id, user_id, create_time, device_id, country_code, platform
    JOIN ON：acc.user_id = ad.user_id

  [LEFT] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_name, short_play_code
    JOIN ON：ad.short_play_code = sp.short_play_code

  [LEFT] `dim.dim_mg_optimizer_view`  别名 `op`
    用到字段：optimizer_group_id, optimizer_group_name, del_flag, optimizer_short_name
    JOIN ON：ad.optimizer = op.optimizer_short_name AND optimizer_short_name <> '' AND NOT optimizer_short_name IS NULL AND op.del_flag = 0

  [LEFT] `order_info`
    用到字段：order_user_id, subscribe_user_id
    JOIN ON：COALESCE(acc.user_id, ad.user_id) = COALESCE(order_info.order_user_id, order_info.subscribe_user_id)

  [LEFT] `active`
    用到字段：os_version, app_language, app_version, user_id
    JOIN ON：COALESCE(acc.user_id, ad.user_id) = active.user_id

  [LEFT] 内联子查询 `report`
    来源表：dim.dim_bs_app_report_view
    过滤条件：CAST(create_time AS DATE) = '${date_var}'

  [LEFT] `register`
    用到字段：os_version, app_language, app_version, user_id
    JOIN ON：COALESCE(acc.user_id, ad.user_id) = register.user_id

**全部来源表**：dim.dim_user_account_view | dwd.dwd_ad_bs_ad_match_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dwd.dwd_flow_app_event_all_view | dwm.dwm_user_wide_active_1d | ad | dim.dim_short_play_id_info | dim.dim_mg_optimizer_view | order_info | active | register