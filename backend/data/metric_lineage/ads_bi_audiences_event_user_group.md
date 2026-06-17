# ads.ads_bi_audiences_event_user_group

## 业务说明

**定义**：统计App受众事件触发用户的支付转化情况，用于分析受众群组变现效果。

**使用场景**：运营和商业化团队使用，用于评估不同受众群组的事件转化率和付费价值，优化变现策略。


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选支付成功或已完成的单买订单
- `status IN (1, 2, 5)` → 筛选生效或续订成功的有效订阅记录


### 来源表作用

- `dim.dim_inapp_sku_product_view` — 提供内购单买SKU产品维度信息
- `dim.dim_sub_product_info_view` — 提供订阅类产品的维度信息
- `ods.ods_mg_sku_model_config` — 提供SKU模型的底层配置信息
- `dwd.dwd_trade_bs_order_view` — 提供单买订单的交易明细与金额
- `dwd.dwd_trade_subscription_user_view` — 提供订阅用户的交易明细与金额
- `dwm.dwm_trade_user_pay_success_1d` — 提供用户每日支付成功的汇总状态
- `dwd.dwd_flow_app_audiences_event_view` — 提供受众群组的事件触发流量明细

---

文件：ads/ads_bi_audiences_event_user_group.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dim.dim_inapp_sku_product_view`  别名 `b1`
    用到字段：gp_sku_id, dt, order_no, template_id, product_id, user_id, sku_id, dollar, real_dollar, rn, pay_time, create_time, order_status, status, lst_tm

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b2`
    用到字段：subscription_template_id, sku_id, dt, order_no, template_id, product_id, user_id, dollar, real_dollar, rn, pay_time, create_time, order_status, status, lst_tm

  [MAIN] `ods.ods_mg_sku_model_config`  别名 `c1`
    用到字段：fid, id, dt, order_no, template_id, user_id, product_id, sku_id, dollar, real_dollar, rn, pay_time, create_time, order_status, status, lst_tm

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：dt, order_no, user_id, sku_id, dollar, pay_time, order_status
    过滤条件：WHERE dt >= '2025-07-02' AND order_status IN (2, 5) AND pay_time >= '2025-07-02 21:30:00'

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, order_no, user_id, product_id, real_dollar, create_time, status
    过滤条件：WHERE dt >= '2025-07-02' AND status IN (1, 2, 5) AND create_time >= '2025-07-02 21:30:00'

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`
    用到字段：dt, order_no, template_id, lst_tm
    过滤条件：WHERE dt >= '2025-07-02'

### CTE: sc

  [MAIN] `dwd.dwd_flow_app_audiences_event_view`  别名 `a`
    用到字段：dt, monetization_id, audience_id, user_id, event_time, event_extra
    过滤条件：WHERE a.dt = '${date_var}' AND a.dt >= '2025-07-02' AND a.event_time >= '2025-07-02 21:30:00'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t2`

**全部来源表**：dim.dim_inapp_sku_product_view | dim.dim_sub_product_info_view | ods.ods_mg_sku_model_config | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dwm.dwm_trade_user_pay_success_1d | dwd.dwd_flow_app_audiences_event_view