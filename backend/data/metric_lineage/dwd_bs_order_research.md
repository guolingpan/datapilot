# dwd.dwd_bs_order_research

## 业务说明

**定义**：记录每日订单支付明细及修复决策信息，用于底层订单分析。

**使用场景**：数据分析师和运营人员使用，用于追踪用户支付行为与订单修复情况，辅助订单转化与异常处理的业务决策。


### 过滤条件含义

- `WHERE CAST(HOURS_ADD(a.pay_time, 8) AS DATE) = '${date_var}'` → 筛选北京时间指定日期的支付订单


### 来源表作用

- `ods.ods_bs_order` — 提供基础订单支付明细数据
- `dwm.dwm_order_fix_decision_1d` — 提供订单修复决策状态数据

---

文件：dwd/dwd_bs_order_research.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] `ods.ods_bs_order`  别名 `a`
    用到字段：user_id, pay_time
    过滤条件：WHERE CAST(HOURS_ADD(a.pay_time, 8) AS DATE) = '${date_var}'

  [LEFT] 内联子查询 `b`
    来源表：dwm.dwm_order_fix_decision_1d
    过滤条件：dt = '${date_var}'

**全部来源表**：ods.ods_bs_order