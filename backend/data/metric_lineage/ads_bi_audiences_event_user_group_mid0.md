# ads.ads_bi_audiences_event_user_group_mid0

## 业务说明

**定义**：统计用户行为事件与支付订阅情况，用于构建用户分群的中间表。

**使用场景**：运营和BI团队使用，用于分析用户行为与付费转化，辅助制定精准营销和用户分群策略。


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选支付成功或已完成的订单
- `status IN (1, 2, 5) AND first_subscription <> 1` → 筛选有效的非首订（续订）记录


### 来源表作用

- `dim.dim_inapp_sku_product_view` — 提供应用内商品SKU基础信息
- `dim.dim_sub_product_info_view` — 提供订阅商品基础信息
- `dim.dim_sku_model_config_view` — 提供SKU模型配置信息
- `dwd.dwd_trade_bs_order_view` — 提供用户基础订单支付明细
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅及续订明细
- `dwm.dwm_trade_user_pay_success_1d` — 提供用户每日支付成功汇总状态
- `dwd.dwd_flow_app_audiences_event_view` — 提供用户App内行为事件明细

---

文件：ads/ads_bi_audiences_event_user_group_mid0.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dim.dim_inapp_sku_product_view`  别名 `b1`
    用到字段：renewal_count, gp_sku_id, product_name, dt, order_no, template_id, product_id, user_id, sku_id, dollar, real_dollar, rn, pay_time, first_subscription, order_status, create_time, status, lst_tm

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b2`
    用到字段：renewal_count, subscription_template_id, sku_id, subscription_id, name, dt, order_no, template_id, product_id, user_id, dollar, real_dollar, rn, pay_time, first_subscription, order_status, create_time, status, lst_tm

  [MAIN] `dim.dim_sku_model_config_view`  别名 `c1`
    用到字段：renewal_count, fid, id, dt, order_no, template_id, user_id, product_id, sku_id, dollar, real_dollar, rn, pay_time, first_subscription, order_status, create_time, status, lst_tm

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：dt, order_no, user_id, sku_id, dollar, pay_time, order_status
    过滤条件：WHERE dt >= '2025-07-02' AND order_status IN (2, 5) AND pay_time >= '2025-07-02 21:30:00'

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, order_no, user_id, product_id, renewal_count, real_dollar, first_subscription, create_time, status
    过滤条件：WHERE dt >= '2025-07-02' AND status IN (1, 2, 5) AND create_time >= '2025-07-02 21:30:00' AND first_subscription <> 1 /* 不包括首订的订单 */

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`
    用到字段：dt, order_no, template_id, lst_tm
    过滤条件：WHERE dt >= '2025-07-02'

### CTE: sc

  [MAIN] `dwd.dwd_flow_app_audiences_event_view`  别名 `a`
    用到字段：dt, monetization_id, audience_id, user_id, event_extra, event_time
    过滤条件：WHERE a.dt = '${date_var}' AND a.dt >= '2025-07-02' AND a.event_time >= '2025-07-02 21:30:00'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t2`

**全部来源表**：dim.dim_inapp_sku_product_view | dim.dim_sub_product_info_view | dim.dim_sku_model_config_view | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dwm.dwm_trade_user_pay_success_1d | dwd.dwd_flow_app_audiences_event_view