# ads.ads_bi_create_third_pay_data_1d

## 业务说明

**定义**：每日第三方支付创建与转化数据，用于分析支付漏斗与营收情况。

**使用场景**：商业化产品和运营人员使用，用于监控第三方支付的点击转化率、订单量及营收金额，优化支付体验。


### 指标含义

- `create_pay_unt` — 点击第三方支付“立即支付”的去重用户数
- `pay_unt` — 实际完成支付的去重用户数
- `pay_cnt` — 实际完成支付的订单总笔数
- `pay_amt` — 实际完成支付的订单总金额


### 过滤条件含义

- `WHERE dt = '${date_var}' AND event_name IN ('third_party_payment_pay_now_click') AND NOT user_id IS NULL` → 筛选第三方支付点击事件且用户ID非空


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户点击立即支付的埋点行为数据
- `dim.dim_user_account_view` — 提供用户的账号及商品属性维度信息
- `dwm.dwm_trade_user_order_1d` — 提供用户每日实际订单交易汇总数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户每日实际订阅交易汇总数据

---

文件：ads/ads_bi_create_third_pay_data_1d.sql
层级：ads

## CTE 血缘

### CTE: third_party_payment_pay_now_click

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：dt, event_id, event_name, user_id, event_extra, server_time, platform, os_version, sys_language, app_language, country_code, app_version
    过滤条件：WHERE dt = '${date_var}' AND event_name IN ('third_party_payment_pay_now_click') AND NOT user_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：third_party_payment_pay_now_click
    过滤条件：dt = '${date_var}'

  [LEFT] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, create_time, sku_id, product_id
    JOIN ON：a.user_id = b.user_id

  [LEFT] 内联子查询 `c`
    来源表：dwm.dwm_trade_user_order_1d, dwm.dwm_trade_user_subscribe_1d
    过滤条件：dt = '${date_var}'

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9

**输出指标（聚合）**：
  - `create_pay_unt` = `COUNT(DISTINCT a.user_id) AS create_pay_unt /* 创建订单人数 */`
  - `pay_unt` = `COUNT(DISTINCT c.user_id) AS pay_unt`
  - `pay_cnt` = `COALESCE(SUM(c.pay_cnt), 0) AS pay_cnt`
  - `pay_amt` = `COALESCE(SUM(c.pay_amt), 0) AS pay_amt`

**全部来源表**：dwd.dwd_flow_app_event_all_view | dim.dim_user_account_view