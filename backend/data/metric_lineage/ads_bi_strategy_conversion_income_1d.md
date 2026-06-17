# ads.ads_bi_strategy_conversion_income_1d

## 业务说明

**定义**：统计近30天各受众策略的广告成本与转化收入，用于ROI分析。

**使用场景**：商业化运营和投放优化师使用，用于评估不同受众策略的投入产出比(ROI)，优化广告投放和变现策略。


### 指标含义

- `pay_amt` — 策略带来的总支付与订阅收入金额
- `cost_amt` — 策略消耗的广告投放总成本金额


### 过滤条件含义

- `order_status IN (2, 5)` → 仅统计已支付或已完成的有效订单
- `status IN (1, 5)` → 仅统计生效或续订的有效订阅记录


### 来源表作用

- `dwd.dwd_flow_app_audiences_event_view` — 提供基础受众流量及事件明细
- `dim.dim_user_account_view` — 提供用户账户基础维度信息
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买订单收入数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户连续订阅收入数据
- `dwm.dwm_ad_advert_place_cost_1d` — 提供广告投放成本数据
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因与匹配明细
- `dwm.dwm_trade_user_recharge_show_1d` — 提供充值页面曝光数据
- `dwm.dwm_trade_user_pay_success_1d` — 提供支付成功事件数据

---

文件：ads/ads_bi_strategy_conversion_income_1d.sql
层级：ads

## CTE 血缘

### CTE: base_user

  [MAIN] `dwd.dwd_flow_app_audiences_event_view`  别名 `a`
    用到字段：dt, monetization_id, audience_id, user_id, event_time, event_extra
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}'

### CTE: pay

  [MAIN] `base_user`  别名 `a`
    用到字段：dt, monetization_id, audience_id, country_code, app_language, app_version, user_id, pay_amt, order_status, status

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dt, pay_amt, order_status, status

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_amt, order_status
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= DATE_ADD('${date_var}', 30, 'DAY') AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_amt, status
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= DATE_ADD('${date_var}', 30, 'DAY') AND status IN (1, 5)

### CTE: cost

  [MAIN] `base_user`  别名 `a`
    用到字段：dt, monetization_id, audience_id, country_code, app_language, app_version, user_id, campaign_id, is_valid_report_v3

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：dt, user_id, campaign_id, is_valid_report_v3

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`
    用到字段：dt, campaign_id, cost_amt
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, user_id, campaign_id, is_valid_report_v3
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}' AND is_valid_report_v3 = 1

### CTE: page

  [MAIN] `base_user`  别名 `a`
    用到字段：dt, monetization_id, audience_id, country_code, app_language, app_version, recharge_show_cnt, pay_cnt, recharge_temple_show_cnt, inapp_pay_cnt, subscribe_temple_show_cnt, subscribe_pay_cnt, user_id, event_name, sort, scene

  [MAIN] `dwm.dwm_trade_user_recharge_show_1d`
    用到字段：dt, monetization_id, audience_id, user_id, event_name
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}' AND event_name = 'recharge_show'

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`
    用到字段：dt, monetization_id, audience_id, user_id, sort, scene
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}' AND NOT scene IN ('third_party_payment')

  [MAIN] `dwm.dwm_trade_user_recharge_subscribe_temple_show_1d`
    用到字段：dt, monetization_id, audience_id, user_id, event_name
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}'

### CTE: sub

  [MAIN] `base_user`  别名 `a`
    用到字段：dt, monetization_id, audience_id, country_code, app_language, app_version, user_id, first_subscription, renewal_count

  [MAIN] ```  别名 `dwd`
    用到字段：dt, user_id, first_subscription, renewal_count

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dwd.dwd_flow_app_audiences_event_view
    过滤条件：dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}'

**全部来源表**：dwd.dwd_flow_app_audiences_event_view | base_user | dim.dim_user_account_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_ad_advert_place_cost_1d | dwd.dwd_ad_bs_ad_match_view | dwm.dwm_trade_user_recharge_show_1d | dwm.dwm_trade_user_pay_success_1d | dwm.dwm_trade_user_recharge_subscribe_temple_show_1d | `