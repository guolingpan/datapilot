# dws.dws_trade_user_pay_history_td

## 业务说明

**定义**：统计用户历史至今的累计支付情况，面向用户价值分析场景。

**使用场景**：运营和用户增长团队使用，用于评估用户生命周期价值（LTV），制定用户分层营销策略及会员权益发放规则。


### 指标含义

- `total_pay_amount` — 用户历史至今累计支付的有效订单总金额
- `total_pay_count` — 用户历史至今累计支付的有效订单总次数


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选已支付或已完成的有效订单


### 来源表作用

- `dwd.dwd_trade_bs_order_view` — 提供基础的订单明细及状态数据

---

文件：dws/dws_trade_user_pay_history_td.sql
层级：dws

## CTE 血缘

### CTE: today

## 最终 SELECT 血缘

  [MAIN] `dwd.dwd_trade_bs_order_view`
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

**全部来源表**：dwd.dwd_trade_bs_order_view