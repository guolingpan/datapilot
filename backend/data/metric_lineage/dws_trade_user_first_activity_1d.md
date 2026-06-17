# dws.dws_trade_user_first_activity_1d

## 业务说明

**定义**：统计每日用户首次参与营销活动产生的交易（订阅与内购）转化与营收数据。

**使用场景**：市场与运营人员使用，用于评估各类营销活动、推荐资源位对新用户首次付费的转化贡献及营收表现，优化投放策略。


### 指标含义

- `pay_cnt` — 首次参与活动的成功付费订单总数
- `pay_amt` — 首次参与活动的成功付费总金额


### 过滤条件含义

- `WHERE (first_subscription = 1 AND NOT a1.activity_id IS NULL AND CAST(a1.activity_id AS TEXT) <> '') OR (a1.first_subscription = 2 AND NOT a2.activity_id IS NULL AND CAST(a2.activity_id AS TEXT) <> '' AND a1.activity_id IS NULL)` → 筛选首次订阅且明确关联营销活动的数据
- `WHERE dt = '${date_var}' AND status IN (1, 2, 5)` → 筛选支付状态为成功的订阅订单
- `WHERE COALESCE(a1.activity_id, a2.activity_id, '') <> ''` → 筛选明确关联营销活动的内购商品
- `WHERE dt = '${date_var}' AND order_status IN (2, 5)` → 筛选支付状态为成功的内购订单


### 来源表作用

- `dim.dim_sub_product_info_view` — 提供订阅商品及活动归属维度信息
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅订单明细及交易状态
- `dwm.dwm_trade_user_pay_success_1d` — 提供用户支付成功的底层明细数据
- `dim.dim_inapp_sku_product_view` — 提供内购商品及活动归属维度信息
- `dwd.dwd_trade_bs_order_view` — 提供用户内购订单明细及交易状态
- `dim.dim_mg_marketing_link_view` — 补充营销链接维度信息
- `dim.dim_mg_marketing_campaign_view` — 补充营销活动维度信息
- `dim.dim_resource_recommend_view` — 补充推荐资源位维度信息

---

文件：dws/dws_trade_user_first_activity_1d.sql
层级：dws

## CTE 血缘

### CTE: activity_sub_user

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b2`
    用到字段：activity_name, name, sku_id, subscription_id, product_id, dt, order_no, user_id, first_subscription, country_code, app_language, platform, activity_id, offer_id, app_version, first_subscription_order_no, resource_bit_id, scene, real_dollar, rn, status, sku, lst_tm
    过滤条件：WHERE (first_subscription = 1 AND NOT a1.activity_id IS NULL AND CAST(a1.activity_id AS TEXT) <> '') OR (a1.first_subscription = 2 AND NOT a2.activity_id IS NULL AND CAST(a2.activity_id AS TEXT) <> '' AND a1.activity_id IS NULL)

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, order_no, user_id, first_subscription, country_code, app_language, platform, activity_id, offer_id, app_version, first_subscription_order_no, sku_id, real_dollar, product_id, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`
    用到字段：dt, order_no, country_code, app_language, platform, activity_id, activity_name, app_version, resource_bit_id, scene, sku, lst_tm
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', 1) AND dt <= DATE_ADD('${date_var}', 1, 'DAY') AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> ''

### CTE: activity_iap_user

  [MAIN] `dim.dim_inapp_sku_product_view`  别名 `b1`
    用到字段：activity_name, product_name, gp_sku_id, product_id, dt, order_no, user_id, country_code, app_language, platform, activity_id, app_version, sku1_id, sku_id, resource_bit_id, scene, dollar, rn, order_status, sku, lst_tm
    过滤条件：WHERE COALESCE(a1.activity_id, a2.activity_id, '') <> ''

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：dt, order_no, user_id, country_code, app_language, platform, activity_id, app_version, sku1_id, dollar, sku_id, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`
    用到字段：dt, order_no, country_code, app_language, platform, activity_id, activity_name, app_version, resource_bit_id, scene, sku, lst_tm
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', INTERVAL '1' DAY) AND dt <= DATE_ADD('${date_var}', INTERVAL '1' DAY, 'DAY') AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> ''

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`
    来源表：activity_sub_user

  [LEFT] `dim.dim_mg_marketing_link_view`  别名 `b`
    用到字段：link_title, id
    JOIN ON：t1.activity_id = b.id

  [LEFT] `dim.dim_mg_marketing_campaign_view`  别名 `c`
    用到字段：campaign_name, id
    JOIN ON：t1.activity_id = c.id

  [LEFT] `dim.dim_resource_recommend_view`  别名 `re`
    用到字段：audiences_ids, id
    JOIN ON：t1.resource_bit_id = re.id

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 / 16 / 17 / 18 / 19 / 20

**输出指标（聚合）**：
  - `pay_cnt` = `COUNT(1) AS pay_cnt`
  - `pay_amt` = `SUM(t1.pay_amt) AS pay_amt`

**全部来源表**：dim.dim_sub_product_info_view | dwd.dwd_trade_subscription_user_view | dwm.dwm_trade_user_pay_success_1d | dim.dim_inapp_sku_product_view | dwd.dwd_trade_bs_order_view | dim.dim_mg_marketing_link_view | dim.dim_mg_marketing_campaign_view | dim.dim_resource_recommend_view