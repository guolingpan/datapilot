# ads.ads_bi_audiences_third_pay_data_1d_mid

## 业务说明

**定义**：统计第三方支付渠道订阅用户的支付、续订及留存情况的日级中间表。

**使用场景**：商业化运营和财务团队用于分析第三方支付的订阅转化、续订表现，辅助制定营收策略。


### 指标含义

- `pay_cnt` — 成功支付的订阅订单总数
- `pay_amt` — 成功支付的订阅总金额
- `1_sub_unt` — 第1次订阅的用户数
- `2_sub_unt` — 第2次订阅的用户数
- `3_sub_unt` — 第3次订阅的用户数
- `4_sub_unt` — 第4次订阅的用户数
- `5_sub_unt` — 第5次订阅的用户数
- `6_sub_unt` — 第6次订阅的用户数
- `7_sub_unt` — 第7次订阅的用户数
- `8_sub_unt` — 第8次订阅的用户数
- `9_sub_unt` — 第9次订阅的用户数
- `10_sub_unt` — 第10次订阅的用户数
- `over_10_sub_unt` — 订阅次数超过10次的用户数
- `re_sub_unt` — 发生续订（复购）的用户数
- `re_sub_cnt` — 续订（复购）的订单总数
- `re_pay_amt` — 续订（复购）产生的总金额
- `fst_sub_user` — 首次完成订阅的用户数


### 过滤条件含义

- `order_type IN (3, 4, 5, 6) AND status IN (1, 2, 5)` → 筛选特定第三方支付方式且状态为成功的订单
- `first_subscription = 1` → 筛选用户的首次订阅记录


### 来源表作用

- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅订单明细、支付金额及状态
- `dim.dim_sub_product_info_view` — 提供订阅产品的SKU及基础属性信息
- `dim.dim_user_account_view` — 提供用户账号的注册时间等基础信息

---

文件：ads/ads_bi_audiences_third_pay_data_1d_mid.sql
层级：ads

## CTE 血缘

### CTE: sub_data

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：dt, user_id, country_code, app_language, platform, order_type, order_no, status, real_dollar, product_id, first_subscription
    过滤条件：WHERE a.dt >= '2026-01-09' AND a.order_type IN (3, 4, 5, 6) AND a.status IN (1, 2, 5)

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b`
    用到字段：subscription_id, sku_id, product_id, dt
    过滤条件：WHERE a.dt >= '2026-01-09' AND a.order_type IN (3, 4, 5, 6) AND a.status IN (1, 2, 5)

  [MAIN] `dim.dim_user_account_view`  别名 `c`
    用到字段：user_id, dt, create_time
    过滤条件：WHERE a.dt >= '2026-01-09' AND a.order_type IN (3, 4, 5, 6) AND a.status IN (1, 2, 5)

### CTE: reten_data

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, user_id, first_subscription, status, order_type
    过滤条件：WHERE dt >= '2026-01-09' AND first_subscription = 1 AND order_type IN (3, 4, 5, 6) AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] `sub_data`  别名 `a`
    用到字段：dt, user_id, country_code, app_language, platform, user_type, order_type, product_type, product_id, product_name, pay_cnt, pay_amt, 1_sub_unt, 2_sub_unt, 3_sub_unt, 4_sub_unt, 5_sub_unt, 6_sub_unt, 7_sub_unt, 8_sub_unt, 9_sub_unt, 10_sub_unt, over_10_sub_unt, re_sub_unt, re_sub_cnt, re_pay_amt, fst_sub_user, order_no, order_status, status, real_dollar, first_subscription

  [LEFT] `reten_data`  别名 `b`
    用到字段：2_reten_unt, 3_reten_unt, 4_reten_unt, 5_reten_unt, 6_reten_unt, 7_reten_unt, 8_reten_unt, 9_reten_unt, 10_reten_unt, over_10_reten_unt, dt, user_id, rn, subscription_id, sku_id, order_no, product_id
    JOIN ON：a.dt = b.dt AND a.user_id = b.user_id /* where a.user_id=38179056 */ /* order by 1 */

**全部来源表**：dwd.dwd_trade_subscription_user_view | dim.dim_sub_product_info_view | dim.dim_user_account_view | sub_data | reten_data