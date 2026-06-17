# ads.ads_bi_audiences_event_user_group_mid2

## 业务说明

**定义**：统计用户首次订阅及支付产品信息，用于构建受众用户群。

**使用场景**：营销和运营团队使用，用于圈选特定首订用户群体，制定精准营销和二次转化策略。


### 指标含义

- `pay_amt` — 用户订阅支付的金额汇总
- `renewal_count` — 用户的历史续订次数统计
- `real_dollar` — 用户实际支付的美元金额汇总


### 过滤条件含义

- `status IN (1, 2, 5) AND create_time >= '2025-07-02 21:30:00' AND first_subscription = 1` → 筛选指定时间后的有效首次订阅订单


### 来源表作用

- `dim.dim_inapp_sku_product_view` — 提供应用内SKU产品基础属性
- `dim.dim_sub_product_info_view` — 提供订阅产品的详细信息
- `dim.dim_sku_model_config_view` — 提供SKU的模型配置信息
- `dwd.dwd_trade_subscription_user_view` — 提供用户订阅交易明细及首订状态
- `dwm.dwm_trade_user_pay_success_1d` — 提供用户支付成功的交易记录

---

文件：ads/ads_bi_audiences_event_user_group_mid2.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dim.dim_inapp_sku_product_view`  别名 `b1`
    用到字段：user_id, pay_amt, renewal_count, gp_sku_id, product_name, dt, order_no, product_id, template_id, real_dollar, first_subscription_order_no, rn, first_subscription, create_time, status, lst_tm

  [MAIN] `dim.dim_sub_product_info_view`  别名 `b2`
    用到字段：user_id, pay_amt, renewal_count, subscription_template_id, sku_id, name, subscription_id, dt, order_no, product_id, template_id, real_dollar, first_subscription_order_no, rn, first_subscription, create_time, status, lst_tm

  [MAIN] `dim.dim_sku_model_config_view`  别名 `c1`
    用到字段：user_id, pay_amt, renewal_count, fid, id, dt, order_no, product_id, template_id, real_dollar, first_subscription_order_no, rn, first_subscription, create_time, status, lst_tm

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, order_no, user_id, product_id, renewal_count, real_dollar, first_subscription, create_time, status
    过滤条件：WHERE dt >= '2025-07-02' AND status IN (1, 2, 5) AND create_time >= '2025-07-02 21:30:00' AND first_subscription = 1 /* 首订的订单 */

  [MAIN] `dwm.dwm_trade_user_pay_success_1d`
    用到字段：dt, order_no, template_id, lst_tm
    过滤条件：WHERE dt >= '2025-07-02'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：dim.dim_inapp_sku_product_view | dim.dim_sub_product_info_view | dim.dim_sku_model_config_view | dwd.dwd_trade_subscription_user_view | dwm.dwm_trade_user_pay_success_1d