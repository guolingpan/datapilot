# ads.ads_core_hours_metrics_monitoring_1h

## 业务说明

**定义**：统计每小时的收入、活跃用户及ARPU，用于核心业务小时级监控。

**使用场景**：运营和管理层使用。用于小时级监控大盘收入、活跃用户及客单价趋势，及时发现业务异常或评估活动效果。


### 指标含义

- `hours_income` — 统计每小时的业务总收入（订单金额求和）
- `hours_active_user_count` — 统计每小时的活跃用户总数（DAU求和）
- `hours_arpu` — 每用户平均收入（小时总收入除以活跃用户数）


### 来源表作用

- `dwd.dwd_trade_bs_order_view` — 提供订单交易明细，用于计算收入
- `dwd.dwd_trade_subscription_user_view` — 提供用户活跃与订阅状态，用于计算DAU

---

文件：ads/ads_core_hours_metrics_monitoring_1h.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`
    来源表：dwd.dwd_trade_bs_order_view, dwd.dwd_trade_subscription_user_view
    过滤条件：dt = '${date_var}' AND

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `hours_income` = `COALESCE(SUM(amount), 0) AS hours_income`
  - `hours_active_user_count` = `COALESCE(SUM(dau), 0) AS hours_active_user_count`
  - `hours_arpu` = `COALESCE(SUM(amount) / NULLIF(SUM(dau), 0), 0) AS hours_arpu`

**全部来源表**：