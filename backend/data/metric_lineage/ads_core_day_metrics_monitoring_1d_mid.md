# ads.ads_core_day_metrics_monitoring_1d_mid

## 业务说明

**定义**：每日核心业务大盘指标监控表，用于追踪收入、活跃及转化情况。

**使用场景**：管理层和运营团队用于监控每日核心业务健康度，评估拉新、活跃及营收转化效果，辅助业务决策。


### 指标含义

- `all_income` — 每日总收入金额
- `new_all_income` — 每日新用户产生的总收入金额
- `new_pay_unt` — 每日新增的付费用户数（去重）
- `dau` — 每日活跃用户数（去重）
- `new_unt` — 每日新增用户数（去重）
- `recharge_show_cnt` — 每日充值页面的展示次数
- `order_create_cnt` — 每日创建的订单总数


### 过滤条件含义

- `event_name IN ('interactive', 'app_start', 'app_launch')` → 筛选互动、启动等有效活跃行为
- `event_name = 'recharge_show'` → 筛选充值页面展示事件


### 来源表作用

- `ads.` — 提供每日收入与新增付费用户数据
- `dwm.dwm_user_wide_active_1d` — 提供每日用户活跃行为明细数据
- `ads.ads_wide_user_create_v3_1d` — 提供每日新增用户明细数据
- `dwm.dwm_trade_wide_order_create_` — 提供每日订单创建明细数据

---

文件：ads/ads_core_day_metrics_monitoring_1d_mid.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：ads.
    过滤条件：dt = '${date_var}'

  [LEFT] 内联子查询 `b`
    来源表：dwm.dwm_user_wide_active_1d
    过滤条件：dt = '${date_var}' AND event_name IN ('interactive', 'app_start', 'app_launch')

  [LEFT] 内联子查询 `c`
    来源表：dwm.dwm_user_wide_active_1d, ads.ads_wide_user_create_v3_1d
    过滤条件：dt = '${date_var}') AS b ON a.user_id = b.user_id WHERE a.dt = '${date_var}'

  [LEFT] 内联子查询 `d`
    来源表：dwm., dwm.dwm_trade_wide_order_create_
    过滤条件：dt = '${date_var}' AND event_name = 'recharge_show'

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `all_income` = `COALESCE(MAX(a.all_income), 0) AS all_income`
  - `new_all_income` = `COALESCE(MAX(a.new_all_income), 0) AS new_all_income`
  - `new_pay_unt` = `BITMAP_UNION(a.new_pay_unt) AS new_pay_unt`
  - `dau` = `BITMAP_UNION(b.dau) AS dau`
  - `new_unt` = `BITMAP_UNION(c.new_unt) AS new_unt`
  - `recharge_show_cnt` = `COALESCE(MAX(d.recharge_show_cnt), 0) AS recharge_show_cnt`
  - `order_create_cnt` = `COALESCE(MAX(d.order_create_cnt), 0) AS order_create_cnt`

**全部来源表**：