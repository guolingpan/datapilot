# ads.ads_bi_activity_sku_info_version2

## 业务说明

**定义**：统计各活动下不同SKU的创单与支付转化情况，用于活动商品分析。

**使用场景**：运营人员用于评估活动中各商品的售卖表现，分析转化漏斗，从而优化活动选品和资源位投放策略。


### 指标含义

- `pay_amt` — 活动商品的支付总金额
- `order_create_cnt` — 活动商品的创建订单总数


### 过滤条件含义

- `NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> ''` → 仅保留有关联活动的数据
- `order_create_cnt > 0` → 仅保留有实际创单行为的数据


### 来源表作用

- `dws.dws_trade_user_first_activity_1d` — 提供活动用户的支付金额及明细
- `dwm.dwm_trade_wide_order_create_info_1d` — 提供活动维度的订单创建数量
- `dim.dim_inapp_sku_product_view` — 补充应用内SKU商品基础信息
- `dim.dim_sub_product_info_view` — 补充订阅类商品基础信息
- `dim.dim_resource_recommend_view` — 关联资源位及受众推荐信息

---

文件：ads/ads_bi_activity_sku_info_version2.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dws.dws_trade_user_first_activity_1d`
    用到字段：dt, sku_id, product_id, product_name, activity_id, activity_name, country_code, app_language, platform, app_version, resource_bit_id, user_id, pay_amt
    过滤条件：WHERE dt = '${date_var}'

### CTE: create_order

  [MAIN] `dwm.dwm_trade_wide_order_create_info_1d`  别名 `a1`
    用到字段：dt, activity_id, activity_name, country_code, app_language, platform, app_version, resource_bit_id, sku, user_id, order_create_cnt, product_id
    过滤条件：WHERE dt = '${date_var}' AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> '' AND order_create_cnt > 0

  [MAIN] `dim.dim_inapp_sku_product_view`  别名 `b1`
    用到字段：resource_bit_id, product_id, product_name, order_create_cnt, dt, activity_id
    过滤条件：WHERE dt = '${date_var}' AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> '' AND order_create_cnt > 0

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b2`
    用到字段：resource_bit_id, subscription_id, name, product_id, order_create_cnt, dt, activity_id
    过滤条件：WHERE dt = '${date_var}' AND NOT activity_id IS NULL AND CAST(activity_id AS TEXT) <> '' AND order_create_cnt > 0

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

  [LEFT] `dim.dim_resource_recommend_view`  别名 `rr`
    用到字段：audiences_ids, id
    JOIN ON：t1.resource_bit_id = rr.id

**全部来源表**：dws.dws_trade_user_first_activity_1d | dwm.dwm_trade_wide_order_create_info_1d | dim.dim_inapp_sku_product_view | dim.dim_sub_product_info_view | dim.dim_resource_recommend_view