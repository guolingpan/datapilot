# dwm.dwm_trade_user_pay_success_1d

## 业务说明

**定义**：统计用户单日支付成功金额与次数，用于日交易行为分析。

**使用场景**：运营和分析师用于监控每日交易大盘、计算客单价及分析用户活跃度，辅助制定营销策略。


### 指标含义

- `payment_amount_1d` — 用户单日支付成功的总金额
- `payment_count_1d` — 用户单日支付成功的总次数


### 过滤条件含义

- `pay_status = 'success'` → 仅筛选支付状态为成功的交易记录


### 来源表作用

- `dwd_trade_pay_detail_inc` — 提供基础的交易支付明细及金额数据

---

文件：dwm/dwm_trade_user_pay_success_1d.sql
层级：dwm


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `v`

**全部来源表**：