# ads.ads_bi_audiences_user_ltv

## 业务说明

**定义**：统计受众用户的0-30天生命周期价值(LTV)，用于评估用户变现能力。

**使用场景**：商业化和增长团队使用，用于评估不同受众群体的ROI及长期变现潜力，指导广告投放与运营策略。


### 指标含义

- `unt` — 触发受众事件的去重用户数
- `l0` — 用户触发事件当天的累计贡献收入
- `l1` — 用户触发事件后1天内的累计贡献收入
- `l2` — 用户触发事件后2天内的累计贡献收入
- `l3` — 用户触发事件后3天内的累计贡献收入
- `l5` — 用户触发事件后5天内的累计贡献收入
- `l7` — 用户触发事件后7天内的累计贡献收入
- `l15` — 用户触发事件后15天内的累计贡献收入
- `l30` — 用户触发事件后30天内的累计贡献收入


### 过滤条件含义

- `order_status IN (2, 5)` → 仅统计已支付或成功的有效订单
- `status IN (1, 2, 5)` → 仅统计生效中或已支付的有效订阅


### 来源表作用

- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户每日广告变现收入
- `dwm.dwm_trade_user_order_1d` — 提供用户每日内购订单收入
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户每日订阅收入
- `dwd.dwd_flow_app_audiences_event_view` — 提供受众事件明细及LTV计算起点
- `dim.dim_user_account_view` — 提供用户基础属性用于维度分析

---

文件：ads/ads_bi_audiences_user_ltv.sql
层级：ads

## CTE 血缘

### CTE: pay

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ecpm
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}'

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_amt, order_status
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}' AND order_status IN (2, 5) AND dt >= '2025-07-02'

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_amt, status
    过滤条件：WHERE dt >= DATE_SUB('${date_var}', '30', DAY) AND dt <= '${date_var}' AND status IN (1, 2, 5) AND dt >= '2025-07-02'

### CTE: sc

  [MAIN] `dwd.dwd_flow_app_audiences_event_view`  别名 `a`
    用到字段：dt, monetization_id, user_id, event_extra
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '30', DAY) AND a.dt <= '${date_var}' AND a.dt >= '2025-07-02'

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：platform, user_id, create_time
    过滤条件：WHERE a.dt >= DATE_SUB('${date_var}', '30', DAY) AND a.dt <= '${date_var}' AND a.dt >= '2025-07-02'

## 最终 SELECT 血缘

  [MAIN] `sc`
    用到字段：dt, user_type, platform, country_code, monetization_id, user_id

  [LEFT] `pay`
    用到字段：pay_amt, user_id, dt
    JOIN ON：sc.user_id = pay.user_id AND pay.dt >= sc.dt AND sc.dt <= DATE_ADD(sc.dt, '30', 'DAY')

**分组维度**：1 / 2 / 3 / 4 / 5 / 6

**输出指标（聚合）**：
  - `unt` = `BITMAP_AGG(sc.user_id) AS unt`
  - `l0` = `SUM(CASE WHEN DATEDIFF(pay.dt, sc.dt, DAY) <= 0 THEN pay.pay_amt ELSE 0 END) AS l0`
  - `l1` = `SUM(CASE WHEN DATEDIFF(pay.dt, sc.dt, DAY) <= 1 THEN pay.pay_amt ELSE 0 END) AS l1`
  - `l2` = `SUM(CASE WHEN DATEDIFF(pay.dt, sc.dt, DAY) <= 2 THEN pay.pay_amt ELSE 0 END) AS l2`
  - `l3` = `SUM(CASE WHEN DATEDIFF(pay.dt, sc.dt, DAY) <= 3 THEN pay.pay_amt ELSE 0 END) AS l3`
  - `l5` = `SUM(CASE WHEN DATEDIFF(pay.dt, sc.dt, DAY) <= 5 THEN pay.pay_amt ELSE 0 END) AS l5`
  - `l7` = `SUM(CASE WHEN DATEDIFF(pay.dt, sc.dt, DAY) <= 7 THEN pay.pay_amt ELSE 0 END) AS l7`
  - `l15` = `SUM(CASE WHEN DATEDIFF(pay.dt, sc.dt, DAY) <= 15 THEN pay.pay_amt ELSE 0 END) AS l15`
  - `l30` = `SUM(CASE WHEN DATEDIFF(pay.dt, sc.dt, DAY) <= 30 THEN pay.pay_amt ELSE 0 END) AS l30`

**全部来源表**：dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dwd.dwd_flow_app_audiences_event_view | dim.dim_user_account_view | sc | pay