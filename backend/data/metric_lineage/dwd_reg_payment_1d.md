# dwd.dwd_reg_payment_1d

## 业务说明

**定义**：统计各国家及广告计划下真实用户的每日营收，用于营收归因分析。

**使用场景**：商业化团队与优化师使用，用于评估各国家及广告计划的ROI，优化投放策略，监控支付与订阅收入健康度。


### 指标含义

- `all_pay` — 总支付金额，即所有订单的支付总额
- `all_order` — 普通订单支付金额，即非订阅类订单总额
- `all_subscription` — 订阅订单支付金额，即订阅类订单总额
- `all_subscription_net` — 订阅订单净收入，即扣除费用后的订阅总额


### 过滤条件含义

- `CAST(pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= '${date_var}' AND CAST(pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < DATE_ADD('${date_var}', '1'` → 限定支付时间在指定日期内（北京时间）
- `ods_bs_ad_match.is_stat_report = 1` → 仅统计需要上报的有效广告匹配数据
- `ANTI JOIN ON ods_bs_white_device.device_code = ods_bs_user.device_code OR ods_bs_white_device.user_id = ods_bs_user.user_id` → 排除内部测试设备或测试账号的支付数据


### 来源表作用

- `ods.ods_bs_order` — 提供用户订单支付金额及时间等交易明细
- `ods.ods_bs_user` — 提供用户所属国家及设备基础信息
- `ods.ods_bs_ad_match` — 提供用户匹配的广告计划信息用于归因
- `ods.ods_bs_white_device` — 用于过滤内部测试设备及账号保证数据真实

---

文件：dwd/dwd_reg_payment_1d.sql
层级：dwd


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`
    来源表：ods.ods_bs_order
    过滤条件：CAST(pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= '${date_var}' AND CAST(pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < DATE_ADD('${date_var}', '1'

  [OUTER] `ods.ods_bs_user`
    用到字段：country_code, user_id, create_time, device_code
    JOIN ON：ods_bs_user.user_id = t.user_id

  [OUTER] `ods.ods_bs_ad_match`
    用到字段：campaign_id, user_id, is_stat_report
    JOIN ON：ods_bs_ad_match.user_id = t.user_id AND ods_bs_ad_match.is_stat_report = 1

  [ANTI] `ods.ods_bs_white_device`
    用到字段：device_code, user_id
    JOIN ON：ods_bs_white_device.device_code = ods_bs_user.device_code OR ods_bs_white_device.user_id = ods_bs_user.user_id

**分组维度**：reg_date / dt / ods_bs_user.country_code / ods_bs_ad_match.campaign_id

**输出指标（聚合）**：
  - `all_pay` = `SUM(dollar) AS all_pay`
  - `all_order` = `SUM(order_dollar) AS all_order`
  - `all_subscription` = `SUM(subscription_dollar) AS all_subscription`
  - `all_subscription_net` = `SUM(t.subscription_net) AS all_subscription_net`

**全部来源表**：ods.ods_bs_user | ods.ods_bs_ad_match | ods.ods_bs_white_device