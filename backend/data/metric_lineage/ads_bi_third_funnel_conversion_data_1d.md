# ads.ads_bi_third_funnel_conversion_data_1d

## 业务说明

**定义**：统计每日第三方支付页面的曝光、点击到支付的漏斗转化数据。

**使用场景**：产品和商业化运营使用，用于监控第三方支付转化漏斗，评估支付流程体验，从而优化并提升最终支付转化率。


### 指标含义

- `show_unt` — 第三方支付页面曝光的去重用户数
- `click_unt` — 在第三方支付页点击支付的去重用户数
- `pay_unt` — 最终完成订单支付或订阅的去重用户数


### 过滤条件含义

- `event_name IN ('third_party_payment_page_show', 'third_party_payment_pay_now_click')` → 限定为第三方支付页的曝光和点击事件
- `NOT user_id IS NULL` → 排除未登录或无ID的用户
- `a.event_name = 'third_party_payment_page_show'` → 以支付页曝光作为漏斗分析起点


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供App内支付页曝光与点击行为明细
- `dim.dim_user_account_view` — 提供用户账户相关的基础维度信息
- `dwm.dwm_trade_user_order_1d` — 提供用户订单交易汇总状态用于判断支付
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅交易明细用于判断支付

---

文件：ads/ads_bi_third_funnel_conversion_data_1d.sql
层级：ads

## CTE 血缘

### CTE: third

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('third_party_payment_page_show', 'third_party_payment_pay_now_click') AND NOT user_id IS NULL

### CTE: base_data

  [MAIN] `third`  别名 `a`
    用到字段：dt, user_id, country_code, sys_language, platform, scene, from, event_name
    过滤条件：WHERE a.event_name = 'third_party_payment_page_show'

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：user_id, dt, scene, from, create_time, event_name
    过滤条件：WHERE a.event_name = 'third_party_payment_page_show'

## 最终 SELECT 血缘

  [MAIN] `base_data`  别名 `a`
    用到字段：dt, country_code, sys_language, platform, scene, from, user_type, user_id, clcik_user, event_name, order_status, status, order_type

  [LEFT] 内联子查询 `b`
    来源表：dwm.dwm_trade_user_order_1d, dwd.dwd_trade_subscription_user_view
    过滤条件：a.dt = '${date_var}' AND a.

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7

**输出指标（聚合）**：
  - `show_unt` = `COUNT(DISTINCT a.user_id) AS show_unt`
  - `click_unt` = `COUNT(DISTINCT a.clcik_user) AS click_unt`
  - `pay_unt` = `COUNT(DISTINCT b.user_id) AS pay_unt`

**全部来源表**：dwd.dwd_flow_app_event_all_view | third | dim.dim_user_account_view | base_data