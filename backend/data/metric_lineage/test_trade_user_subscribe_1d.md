# test.test_trade_user_subscribe_1d

## 业务说明

**定义**：统计每日各用户的订阅交易汇总数据，面向会员订阅业务场景。

**使用场景**：会员运营与财务团队使用，用于分析每日用户订阅转化率、续费情况及订阅营收趋势。


### 指标含义

- `total_subscribe_amount_1d` — 用户单日成功订阅的总金额
- `total_subscribe_count_1d` — 用户单日成功订阅的总次数


### 过滤条件含义

- `is_paid = 1` → 仅统计已支付成功的订阅记录


### 来源表作用

- `dwd_trade_subscribe_di` — 提供用户每日订阅交易明细数据

---

文件：test/test_trade_user_subscribe_1d.sql
层级：test


## 最终 SELECT 血缘

**全部来源表**：