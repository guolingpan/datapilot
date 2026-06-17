# ads.ads_cms_payment_statistics

## 业务说明

**定义**：统计第三方支付转化、拒付及欺诈数据，用于支付风控与转化分析。

**使用场景**：支付产品经理与风控团队使用。用于监控支付转化漏斗，评估渠道质量，并及时识别与控制拒付及欺诈风险。


### 指标含义

- `payment_page_request_cnt` — 第三方支付页面请求总次数
- `payment_page_show_cnt` — 第三方支付页面实际曝光总次数
- `pay_now_click_cnt` — 用户点击立即支付按钮的总次数
- `payment_request_cnt` — 当日实际发起第三方支付的订单总数
- `dispute_order_cnt` — 近30天内发生拒付争议的订单总数
- `dispute_dollar_amt` — 近30天内发生拒付争议的美元总金额
- `fraud_order_cnt` — 近30天内被判定为欺诈的订单总数
- `fraud_dollar_amt` — 近30天内欺诈订单的美元总金额


### 过滤条件含义

- `event_name IN ('third_party_payment_page_request', 'third_party_payment_page_show', 'third_party_payment_pay_now_click')` → 筛选第三方支付前端漏斗事件
- `WHERE dict_type = 'third_pay_order_type'` → 筛选第三方支付订单类型字典
- `WHERE dispute_time >= DATE_SUB('${date_var}', '30', DAY) AND dispute_time < DATE_ADD('${date_var}', '1', 'DAY')` → 筛选近30天内发生拒付的记录
- `WHERE fraud_time >= DATE_SUB('${date_var}', '30', DAY) AND fraud_time < DATE_ADD('${date_var}', '1', 'DAY')` → 筛选近30天内发生欺诈的记录


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供支付前端漏斗转化事件数据
- `dim.dim_sys_dict_data_view` — 提供支付订单类型的字典映射
- `dwd.dwd_trade_third_pay_order_view` — 提供第三方支付订单及风控明细
- `dwd.dwd_trade_bs_order_view` — 提供关联的业务订单状态信息
- `dwd.dwd_trade_subscription_user_view` — 提供关联的用户订阅状态信息

---

文件：ads/ads_cms_payment_statistics.sql
层级：ads

## CTE 血缘

### CTE: third_pay_event

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, country_code, event_extra, server_time
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('third_party_payment_page_request', 'third_party_payment_page_show', 'third_party_payment_pay_now_click') AND NOT user_id IS NULL

  [MAIN] `dim.dim_sys_dict_data_view`
    用到字段：dict_label, dict_value, dict_type
    过滤条件：WHERE dict_type = 'third_pay_order_type'

### CTE: payment_requests

  [MAIN] `dwd.dwd_trade_third_pay_order_view`
    用到字段：order_country_code, order_type, payment_type, create_time
    过滤条件：WHERE create_time >= '${date_var}' AND create_time < DATE_ADD('${date_var}', '1', 'DAY')

### CTE: refuse

  [MAIN] `dwd.dwd_trade_third_pay_order_view`
    用到字段：order_country_code, order_type, payment_type, dollar, dispute_time, order_status, dispute_status
    过滤条件：WHERE dispute_time >= DATE_SUB('${date_var}', '30', DAY) AND dispute_time < DATE_ADD('${date_var}', '1', 'DAY')

### CTE: fraud

  [MAIN] `dwd.dwd_trade_third_pay_order_view`
    用到字段：order_country_code, order_type, payment_type, dollar, fraud_time, order_status, fraud_status
    过滤条件：WHERE fraud_time >= DATE_SUB('${date_var}', '30', DAY) AND fraud_time < DATE_ADD('${date_var}', '1', 'DAY')

### CTE: third_pay

  [MAIN] `dwd.dwd_trade_third_pay_order_view`  别名 `third`
    用到字段：order_type, payment_type, order_country_code, order_no, dt, order_status, user_id, first_subscription, dollar, status, real_dollar, real_dollar_net

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：dt, order_status, user_id, dollar, order_no, real_dollar_net
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, user_id, first_subscription, status, real_dollar, real_dollar_net, order_no
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}' AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dwd.dwd_flow_app_event_all_view | dim.dim_sys_dict_data_view | dwd.dwd_trade_third_pay_order_view | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view