# dwm.dwm_trade_user_subscribe_1d

## 业务说明

**定义**：统计每日用户维度的订阅交易汇总数据，面向用户订阅行为分析。

**使用场景**：商业化与运营团队使用，用于监控每日订阅转化趋势、评估订阅收入并制定用户续费策略。


### 指标含义

- `subscribe_cnt_1d` — 用户当日成功支付的订阅订单总数
- `subscribe_amt_1d` — 用户当日成功支付的订阅实际金额


### 过滤条件含义

- `trade_type = 'subscribe' and pay_status = 'success'` → 仅统计已成功支付的订阅订单


### 来源表作用

- `dwd_trade_order_di` — 提供用户每日交易订单明细数据

---

文件：dwm/dwm_trade_user_subscribe_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**全部来源表**：