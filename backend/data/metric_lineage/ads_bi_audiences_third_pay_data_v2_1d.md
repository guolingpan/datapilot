# ads.ads_bi_audiences_third_pay_data_v2_1d

## 业务说明

**定义**：统计每日各受众群体的支付与各阶订阅转化情况，用于变现分析。

**使用场景**：商业化和运营团队使用。用于评估不同受众包的付费意愿及各阶订阅转化率，从而优化投放与变现策略。


### 指标含义

- `pay_unt` — 去重后的支付总人数
- `pay_cnt` — 累计支付总次数
- `pay_amt` — 累计支付总金额
- `1_sub_unt` — 完成首次订阅的去重人数
- `2_sub_unt` — 完成第2次订阅的去重人数
- `3_sub_unt` — 完成第3次订阅的去重人数
- `4_sub_unt` — 完成第4次订阅的去重人数
- `5_sub_unt` — 完成第5次订阅的去重人数
- `6_sub_unt` — 完成第6次订阅的去重人数
- `7_sub_unt` — 完成第7次订阅的去重人数


### 过滤条件含义

- `a.order_type IN (3, 4, 5, 6) AND a.order_status IN (2, 5)` → 筛选特定类型且支付成功的订单
- `a.order_type IN (3, 4, 5, 6) AND a.status IN (1, 2, 5)` → 筛选特定类型且状态有效的订阅
- `WHERE d.tps = 2` → 筛选交易类型为连续订阅的记录
- `WHERE d.tps = 1` → 筛选交易类型为单次内购的记录


### 来源表作用

- `dwd.dwd_flow_app_audiences_event_view` — 提供每日受众触达的用户明细
- `dwd.dwd_trade_bs_order_view` — 提供基础订单交易及金额明细
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅状态及周期明细

---

文件：ads/ads_bi_audiences_third_pay_data_v2_1d.sql
层级：ads

## CTE 血缘

### CTE: au

  [MAIN] `dwd.dwd_flow_app_audiences_event_view`
    用到字段：dt, user_id, audience_id, event_time
    过滤条件：WHERE dt = '${date_var}' /* and user_id in(13750613  ,37886329) */

### CTE: base_data

  [MAIN] `dwd.dwd_trade_bs_order_view`  别名 `a`
    用到字段：dt, user_id, order_type, pay_time, dollar, country_code, app_language, platform, order_status
    过滤条件：WHERE dt <= '${date_var}' AND a.order_type IN (3, 4, 5, 6) AND a.order_status IN (2, 5) /* and user_id=20480169 */

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：dt, user_id, order_type, create_time, real_dollar, country_code, app_language, platform, status
    过滤条件：WHERE a.dt >= '2026-01-09' AND dt <= '${date_var}' AND a.order_type IN (3, 4, 5, 6) AND a.status IN (1, 2, 5) /*  and user_id=20480169 order by dt */

### CTE: fst_pay

  [MAIN] `base_data`  别名 `d`
    用到字段：dt, order_type, country_code, app_language, platform, user_id, pay_amt, create_time

### CTE: fst_sub

  [MAIN] `base_data`  别名 `d`
    用到字段：dt, order_type, user_id, pay_amt, tps, create_time
    过滤条件：WHERE d.tps = 2

### CTE: fst_inapp

  [MAIN] `base_data`  别名 `d`
    用到字段：dt, order_type, user_id, pay_amt, tps, create_time
    过滤条件：WHERE d.tps = 1

### CTE: renew

  [MAIN] `base_data`  别名 `d`
    用到字段：dt, order_type, user_id, pay_amt, tps, create_time
    过滤条件：WHERE d.tps = 2

### CTE: continued_inapp

  [MAIN] `base_data`  别名 `d`
    用到字段：dt, order_type, user_id, pay_amt, tps, create_time
    过滤条件：WHERE d.tps = 1

### CTE: order_data

  [MAIN] `fst_inapp`  别名 `e`
    用到字段：re_pay_unt, re_pay_cnt, re_pay_amt, fst_inapp_amt, fst_inapp_user, order_type, dt

  [MAIN] `continued_inapp`  别名 `g`
    用到字段：re_pay_unt, re_pay_cnt, re_pay_amt, continued_amt, continued_user, order_type, dt

  [MAIN] `fst_sub`  别名 `d`
    用到字段：fst_sub_amt, order_type, dt, fst_sub_user

  [MAIN] `renew`  别名 `f`
    用到字段：renew_amt, renew_user, order_type, dt

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `a`
    用到字段：dt, user_id, country_code, app_language, platform, order_type, pay_cnt, pay_amt, reg_days, order_status
    过滤条件：WHERE a.dt = '${date_var}' AND a.order_type IN (3, 4, 5, 6) AND a.order_status IN (2, 5)

  [MAIN] `ads.ads_bi_audiences_third_pay_data_1d_mid`  别名 `a`
    用到字段：dt, user_id, country_code, app_language, platform, user_type, order_type, pay_cnt, pay_amt, 1_sub_unt, 2_sub_unt, 3_sub_unt, 4_sub_unt, 5_sub_unt, 6_sub_unt, 7_sub_unt, 8_sub_unt, 9_sub_unt, 10_sub_unt, over_10_sub_unt, re_pay_unt, re_pay_cnt, re_pay_amt, 2_reten_unt, 3_reten_unt, 4_reten_unt, 5_reten_unt, 6_reten_unt, 7_reten_unt, 8_reten_unt, 9_reten_unt, 10_reten_unt, over_10_reten_unt
    过滤条件：WHERE a.dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] `order_data`  别名 `a`
    用到字段：dt, country_code, app_language, platform, user_type, order_type, pay_cnt, pay_amt, user_id, real_dollar, order_status, status, 1_sub_unt, 2_sub_unt, 3_sub_unt, 4_sub_unt, 5_sub_unt, 6_sub_unt, 7_sub_unt, 8_sub_unt, 9_sub_unt, 10_sub_unt, over_10_sub_unt, re_sub_unt, re_sub_cnt, re_pay_amt, 2_reten_unt, 3_reten_unt, 4_reten_unt, 5_reten_unt, 6_reten_unt, 7_reten_unt, 8_reten_unt, 9_reten_unt, 10_reten_unt, over_10_reten_unt, re_pay_unt, re_pay_cnt, reg_days

  [LEFT] `au`  别名 `b`
    用到字段：audience_id, dt, user_id
    JOIN ON：a.dt = b.dt AND a.user_id = b.user_id

  [LEFT] `fst_pay`  别名 `c`
    用到字段：fst_pay_amt, fst_pay_user, platform, app_language, country_code, order_type, dt
    JOIN ON：a.dt = c.dt AND a.user_id = c.fst_pay_user AND a.order_type = c.order_type AND a.country_code = c.country_code AND a.app_language = c.app_language AND a.platform = c.platform

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7

**输出指标（聚合）**：
  - `pay_unt` = `COUNT(DISTINCT a.user_id) AS pay_unt`
  - `pay_cnt` = `SUM(a.pay_cnt) AS pay_cnt`
  - `pay_amt` = `SUM(a.pay_amt) AS pay_amt`
  - `1_sub_unt` = `SUM("1_sub_unt") AS "1_sub_unt" /* 首订人数 */`
  - `2_sub_unt` = `SUM("2_sub_unt") AS "2_sub_unt" /* 2订人数 */`
  - `3_sub_unt` = `SUM("3_sub_unt") AS "3_sub_unt" /* 3订人数 */`
  - `4_sub_unt` = `SUM("4_sub_unt") AS "4_sub_unt" /* 4订人数 */`
  - `5_sub_unt` = `SUM("5_sub_unt") AS "5_sub_unt" /* 5订人数 */`
  - `6_sub_unt` = `SUM("6_sub_unt") AS "6_sub_unt" /* 6订人数 */`
  - `7_sub_unt` = `SUM("7_sub_unt") AS "7_sub_unt" /* 7订人数 */`
  - `8_sub_unt` = `SUM("8_sub_unt") AS "8_sub_unt" /* 8订人数 */`
  - `9_sub_unt` = `SUM("9_sub_unt") AS "9_sub_unt" /* 9订人数 */`
  - `10_sub_unt` = `SUM("10_sub_unt") AS "10_sub_unt" /* 10订人数 */`
  - `over_10_sub_unt` = `SUM(over_10_sub_unt) AS over_10_sub_unt /* 大于10订人数 */`
  - `re_pay_unt` = `SUM(re_pay_unt) AS re_pay_unt`
  - `re_pay_cnt` = `SUM(re_pay_cnt) AS re_pay_cnt`
  - `re_pay_amt` = `SUM(re_pay_amt) AS re_pay_amt`
  - `2_reten_unt` = `SUM("2_reten_unt") AS "2_reten_unt" /* 留存指标 */`
  - `3_reten_unt` = `SUM("3_reten_unt") AS "3_reten_unt"`
  - `4_reten_unt` = `SUM("4_reten_unt") AS "4_reten_unt"`
  - `5_reten_unt` = `SUM("5_reten_unt") AS "5_reten_unt"`
  - `6_reten_unt` = `SUM("6_reten_unt") AS "6_reten_unt"`
  - `7_reten_unt` = `SUM("7_reten_unt") AS "7_reten_unt"`
  - `8_reten_unt` = `SUM("8_reten_unt") AS "8_reten_unt"`
  - `9_reten_unt` = `SUM("9_reten_unt") AS "9_reten_unt"`
  - `10_reten_unt` = `SUM("10_reten_unt") AS "10_reten_unt"`
  - `over_10_reten_unt` = `SUM(over_10_reten_unt) AS over_10_reten_unt`
  - `fst_pay_unt` = `COUNT(DISTINCT c.fst_pay_user) AS fst_pay_unt /* --------新增的指标首次付费的 --------- */`
  - `fst_pay_amt` = `SUM(c.fst_pay_amt) AS fst_pay_amt`
  - `fst_inapp_unt` = `SUM(fst_inapp_unt) AS fst_inapp_unt /* 内购的 --------- */`
  - `fst_inapp_amt` = `SUM(fst_inapp_amt) AS fst_inapp_amt`
  - `continued_unt` = `SUM(continued_unt) AS continued_unt`
  - `continued_amt` = `SUM(continued_amt) AS continued_amt`
  - `fst_sub_amt` = `SUM(fst_sub_amt) AS fst_sub_amt /* -----------订阅的 ---------------- */`
  - `renew_unt` = `SUM(renew_unt) AS renew_unt`
  - `renew_amt` = `SUM(renew_amt) AS renew_amt`

**全部来源表**：dwd.dwd_flow_app_audiences_event_view | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | base_data | fst_inapp | continued_inapp | fst_sub | renew | dwm.dwm_trade_user_order_1d | ads.ads_bi_audiences_third_pay_data_1d_mid | order_data | au | fst_pay