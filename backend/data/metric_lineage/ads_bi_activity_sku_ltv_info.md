# ads.ads_bi_activity_sku_ltv_info

## 业务说明

**定义**：统计近30天活动各SKU的用户生命周期价值(LTV)及收益。

**使用场景**：运营和商业化团队使用，用于评估各活动及商品的ROI，优化投放策略和活动资源配置。


### 指标含义

- `pay_cnt` — 用户在活动中的支付总次数
- `pay_amt` — 用户在活动中的支付总金额
- `ecpm` — 用户的广告千次展示收益


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选已支付或已完成的有效订单
- `status IN (1, 2, 5)` → 筛选生效中或已付款的有效订阅
- `rn = 1` → 去重获取最新的资源推荐记录


### 来源表作用

- `ads.ads_bi_activity_sku_ltv_info_mid` — 提供活动、SKU及用户基础转化数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户维度的广告变现收益数据
- `dwm.dwm_trade_user_order_1d` — 提供用户维度的商品订单购买数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户维度的连续订阅收益数据
- `dim.dim_resource_recommend_view` — 提供资源推荐位的维度信息

---

文件：ads/ads_bi_activity_sku_ltv_info.sql
层级：ads

## CTE 血缘

### CTE: base

  [MAIN] `ads.ads_bi_activity_sku_ltv_info_mid`  别名 `a1`
    用到字段：dt, pay_cnt, pay_amt, activity_id, activity_name, country_code, app_language, platform, sku_id, product_id, product_name, user_id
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

**全部来源表**：ads.ads_bi_activity_sku_ltv_info_mid | dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d