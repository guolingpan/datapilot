# ads.ads_bi_activity_sku_info

## 业务说明

**定义**：统计各营销活动下不同SKU的创单与支付转化数据，用于活动效果评估。

**使用场景**：运营和商业化团队使用，用于分析各活动的SKU售卖转化率及营收贡献，以优化活动策略。


### 指标含义

- `pay_amt` — 活动SKU的实际支付金额总和
- `dollar` — 订单对应的标准美元金额
- `real_dollar` — 订单对应的实际支付美元金额
- `renewal_count` — 订阅类SKU的累计续订次数
- `order_creat` — 活动SKU的创建订单数量


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选支付成功或已完成的订单
- `status IN (1, 2, 5)` → 筛选生效、续订或完成的订阅记录
- `NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> ''` → 筛选明确归属于具体营销活动的记录
- `NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> ''` → 筛选明确归属于具体营销活动的创单


### 来源表作用

- `dim.dim_inapp_sku_product_view` — 提供内购SKU的基础属性与维度信息
- `dim.dim_sub_product_info_view` — 提供订阅类SKU的基础属性与维度信息
- `dwd.dwd_trade_bs_order_view` — 提供基础订单的交易状态和金额明细
- `dwd.dwd_trade_subscription_user_view` — 提供订阅用户的续订状态和期数明细
- `dwm.dwm_trade_user_pay_success_1d` — 提供用户支付成功的活动归属信息
- `dwm.dwm_trade_wide_order_create_info_1d` — 提供用户创建订单的活动归属信息
- `dim.dim_resource_recommend_view` — 补充资源推荐位的相关维度信息

---

文件：ads/ads_bi_activity_sku_info.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dim.dim_inapp_sku_product_view`  别名 `b1`
    用到字段：pay_amt, gp_sku_id, product_name, dt, order_no, country_code, app_language, platform, sku_id, activity_id, activity_name, product_id, user_id, renewal_count, dollar, real_dollar, rn, order_status, status, sku, lst_tm

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b2`
    用到字段：pay_amt, sku_id, subscription_id, name, dt, order_no, country_code, app_language, platform, activity_id, activity_name, product_id, user_id, renewal_count, dollar, real_dollar, rn, order_status, status, sku, lst_tm

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：dt, order_no, user_id, sku_id, dollar, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, order_no, user_id, product_id, renewal_count, real_dollar, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`
    用到字段：dt, order_no, country_code, app_language, platform, activity_id, activity_name, sku, lst_tm
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '1', DAY) AND dt <= DATE_ADD('${date_var}', '1', 'DAY') AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> ''

### CTE: create_order

  [MAIN] `dwm.dwm_trade_wide_order_create_info_1d`  别名 `a1`
    用到字段：dt, activity_id, activity_name, country_code, app_language, platform, sku, user_id, order_create_cnt, product_id
    过滤条件：WHERE dt = '${date_var}' AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> '' AND order_create_cnt > 0

  [MAIN] `dim.dim_inapp_sku_product_view`  别名 `b1`
    用到字段：product_id, product_name, order_create_cnt, dt, activity_id
    过滤条件：WHERE dt = '${date_var}' AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> '' AND order_create_cnt > 0

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b2`
    用到字段：subscription_id, name, product_id, order_create_cnt, dt, activity_id
    过滤条件：WHERE dt = '${date_var}' AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> '' AND order_create_cnt > 0

### CTE: resource_recomend

  [MAIN] `dim.dim_resource_recommend_view`
    用到字段：audiences_ids, extend_field, update_time, id

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

  [LEFT] `resource_recomend`  别名 `rr`
    用到字段：audiences_ids, activity_id
    JOIN ON：t1.activity_id = rr.activity_id

**全部来源表**：dim.dim_inapp_sku_product_view | dim.dim_sub_product_info_view | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dwm.dwm_trade_user_pay_success_1d | dwm.dwm_trade_wide_order_create_info_1d | dim.dim_resource_recommend_view | resource_recomend