# dwm.dwm_user_trade_third_party_payment_info_1d

## 业务说明

**定义**：统计每日用户第三方支付行为，用于分析支付转化漏斗。

**使用场景**：支付产品经理与分析师。用于监控第三方支付各环节转化漏斗，定位流失节点，优化支付流程以提升支付转化率。


### 指标含义

- `third_party_payment_show` — 第三方支付入口曝光次数或人数
- `third_party_payment_click` — 第三方支付入口点击次数或人数
- `third_party_payment_page_request` — 第三方支付页面请求次数或人数
- `third_party_payment_page_show` — 第三方支付页面展示次数或人数
- `third_party_payment_pay_now_click` — 第三方支付页点击立即支付的次数或人数


### 过滤条件含义

- `a.event_name IN ('third_party_payment_show', 'third_party_payment_click', 'third_party_payment_page_request', 'third_party_payment_page_show', 'third_party_payment_pay_now_click')` → 筛选第三方支付相关的核心埋点事件


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户App端的基础行为埋点明细数据

---

文件：dwm/dwm_user_trade_third_party_payment_info_1d.sql
层级：dwm

## CTE 血缘

### CTE: third_user

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, platform, user_id, event_id, event_name, os_version, sys_language, country_code, app_language, app_version, event_extra, server_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('third_party_payment_show', 'third_party_payment_click', 'third_party_payment_page_request', 'third_party_payment_page_show', 'third_party_payment_pay_now_click')

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`

**全部来源表**：dwd.dwd_flow_app_event_all_view