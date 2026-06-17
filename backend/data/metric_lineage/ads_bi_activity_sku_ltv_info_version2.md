# ads.ads_bi_activity_sku_ltv_info_version2

## 业务说明

**定义**：统计参与活动用户的近30天SKU粒度生命周期价值(LTV)。

**使用场景**：运营和商业化团队用于评估各活动及SKU的ROI，指导营销预算分配与定价策略优化。


### 指标含义

- `pay_cnt` — 用户在活动期间的有效支付总次数
- `pay_amt` — 用户在活动期间的内购与订阅总支付金额
- `ecpm` — 千次展示收益，用于折算用户的广告变现价值


### 过滤条件含义

- `order_status IN (2, 5)` → 仅统计已支付或已完成的有效订单
- `status IN (1, 2, 5)` → 仅统计生效中或已完成的有效订阅
- `rn = 1` → 取最新或优先级最高的推荐资源


### 来源表作用

- `dws.dws_trade_user_first_activity_1d` — 提供用户首次参与活动的基础属性
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户广告变现收入计算广告LTV
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买收入计算内购LTV
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户连续订阅收入计算订阅LTV
- `dim.dim_resource_recommend_view` — 提供资源推荐相关的维度属性信息

---

文件：ads/ads_bi_activity_sku_ltv_info_version2.sql
层级：ads

## CTE 血缘

### CTE: base

  [MAIN] `dws.dws_trade_user_first_activity_1d`  别名 `a1`
    用到字段：dt, activity_id, activity_name, country_code, app_language, platform, app_version, sku_id, product_id, product_name, user_id, pay_cnt, pay_amt
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}'

### CTE: revenue

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ecpm
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}'

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_amt, order_status
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_amt, status
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}' AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `p`
    来源表：base

  [LEFT] 内联子查询 `c`

  [LEFT] 内联子查询 `rr`
    来源表：dim.dim_resource_recommend_view
    过滤条件：rn = 1

**全部来源表**：dws.dws_trade_user_first_activity_1d | dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d