# ads.ads_bi_pay_inapp_data_1d

## 业务说明

**定义**：统计每日应用内充值与退款指标，用于监控营收与退款健康度。

**使用场景**：运营与财务使用。用于分析营收趋势、新客付费转化、监控退款异常及评估第三方支付表现，优化商业化策略。


### 指标含义

- `pay_unt` — 付费用户数（去重统计）
- `new_pay_unt` — 新增付费用户数
- `pay_amt` — 总付费金额
- `pay_cnt` — 总付费笔数
- `refund_cnt` — 总退款笔数
- `refund_pay_amt` — 总退款金额
- `third_pay_amt` — 第三方渠道支付总金额
- `third_pay_cnt` — 第三方渠道支付总笔数
- `third_refund_cnt` — 第三方渠道退款总笔数
- `third_refund_pay_amt` — 第三方渠道退款总金额


### 过滤条件含义

- `WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}' AND order_status IN (2, 5)` → 筛选近30天内支付成功或已退款的有效订单
- `WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= DATE_ADD('${date_var}', 30, 'DAY') AND order_status IN (2, 5)` → 筛选前后30天内的成功或退款有效订单


### 来源表作用

- `ads.ads_wide_user_create_v3_1d` — 提供用户基础属性及归因维度信息
- `dwm.dwm_trade_user_order_1d` — 提供用户订单交易明细及状态数据

---

文件：ads/ads_bi_pay_inapp_data_1d.sql
层级：ads

## CTE 血缘

### CTE: dim_user

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, reg_tm, country_code, platform, os_version, app_language, app_version, campaign_id, campaign_name, short_play_code, short_play_name, channel, invest, optimizer, optimizer_group_id, optimizer_group_name, user_id, match_id
    过滤条件：WHERE dt <= '${date_var}'

### CTE: recharge

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_amt, pay_cnt, order_status, order_type, reg_tm
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= '${date_var}' AND order_status IN (2, 5)

### CTE: re_pay

  [MAIN] `recharge`  别名 `a`
    用到字段：dt, user_id, new_pay_unt, pay_amt, pay_cnt, refund_cnt, refund_pay_amt, third_pay_amt, third_pay_cnt, third_refund_cnt, third_refund_pay_amt, order_status

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, order_status
    过滤条件：WHERE dt >= DATE_ADD('${date_var}', -30, 'DAY') AND dt <= DATE_ADD('${date_var}', 30, 'DAY') AND order_status IN (2, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 ```

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `pay_unt` = `COUNT(DISTINCT a.pay_unt) AS pay_unt`
  - `new_pay_unt` = `SUM(a.new_pay_unt) AS new_pay_unt`
  - `pay_amt` = `SUM(a.pay_amt) AS pay_amt`
  - `pay_cnt` = `SUM(a.pay_cnt) AS pay_cnt`
  - `refund_cnt` = `SUM(a.refund_cnt) AS refund_cnt`
  - `refund_pay_amt` = `SUM(a.refund_pay_amt) AS refund_pay_amt`
  - `third_pay_amt` = `SUM(a.third_pay_amt) AS third_pay_amt`
  - `third_pay_cnt` = `SUM(a.third_pay_cnt) AS third_pay_cnt`
  - `third_refund_cnt` = `SUM(a.third_refund_cnt) AS third_refund_cnt`
  - `third_refund_pay_amt` = `SUM(a.third_refund_pay_amt) AS third_refund_pay_amt`
  - `d0_repay_unt` = `SUM(a.d0_repay_unt) AS d0_repay_unt`
  - `d1_repay_unt` = `SUM(a.d1_repay_unt) AS d1_repay_unt`
  - `d7_repay_unt` = `SUM(a.d7_repay_unt) AS d7_repay_unt`
  - `d30_repay_unt` = `SUM(a.d30_repay_unt) AS d30_repay_unt`
  - `reg_unt` = `SUM(a.reg_unt) AS reg_unt`
  - `recharge_show_cnt` = `SUM(a.recharge_show_cnt) AS recharge_show_cnt`
  - `active_unt` = `SUM(a.active_unt) AS active_unt /*  交互活跃 */`
  - `od_create_unt` = `SUM(a.od_create_unt) AS od_create_unt /*  创建订单人数 */`
  - `od_fial_unt` = `SUM(a.od_fial_unt) AS od_fial_unt /*  创建订单失败人数 */`
  - `od_cancel_unt` = `SUM(a.od_cancel_unt) AS od_cancel_unt /*  创建订单取消人数 */`
  - `third_od_cnt` = `SUM(a.third_od_cnt) AS third_od_cnt /* 三方支付创建订单数 */`

**全部来源表**：ads.ads_wide_user_create_v3_1d | dwm.dwm_trade_user_order_1d | recharge