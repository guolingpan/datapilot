# ads.ads_bs_short_play_report_v3

## 业务说明

**定义**：统计短剧维度的内购、广告、订阅等各项收入，用于短剧营收分析。

**使用场景**：运营和投放团队使用，评估各短剧的自然与归因变现能力，优化投放策略。


### 指标含义

- `COALESCE(MAX(t2.iap_income_match), 0)` — 归因到广告计划的短剧内购收入
- `COALESCE(MAX(t1.iap_income_natural), 0)` — 自然流量产生的短剧内购收入
- `COALESCE(MAX(t1.iap_income_other), 0)` — 其他未明确渠道的短剧内购收入
- `COALESCE(MAX(t6.iaa_income_match), 0)` — 归因到广告计划的短剧广告变现收入
- `COALESCE(MAX(t5.iaa_income_natural), 0)` — 自然流量产生的短剧广告变现收入
- `COALESCE(MAX(t5.iaa_income_other), 0)` — 其他未明确渠道的短剧广告变现收入
- `COALESCE(MAX(t4.subscription_income_match), 0)` — 归因到广告计划的短剧订阅收入
- `COALESCE(MAX(t3.subscription_income_natural), 0)` — 自然流量产生的短剧订阅收入
- `COALESCE(MAX(t3.subscription_income_other), 0)` — 其他未明确渠道的短剧订阅收入
- `COALESCE(MAX(t2.h5_income_match), 0)` — 归因到广告计划的H5端短剧收入


### 过滤条件含义

- `a.order_status IN (2, 5)` → 筛选支付成功或已完成的有效订单
- `a.is_test = 2` → 排除测试订单，仅保留真实订单
- `(d.device_code IS NULL OR d.user_id IS NULL)` → 排除内部白名单测试设备的数据
- `event_name = 'ad_impressions'` → 筛选广告曝光事件以计算广告收入


### 来源表作用

- `ods.ods_bs_order` — 提供用户内购订单明细及金额
- `ods.ods_bs_user` — 提供用户基础信息及设备关联
- `ods.ods_mg_campaign` — 提供广告投放计划信息用于归因
- `ods.ods_bs_white_device` — 用于过滤内部测试设备数据
- `ods.ods_bs_subscription_user` — 提供用户订阅记录及金额
- `dwd.dwd_app_event_ad_income_1d` — 提供用户观看广告的曝光事件及收入
- `dwd.dwd_ad_income_rate_1d` — 提供广告收入的汇率或分成比例
- `ods.ods_mg_short_play` — 提供短剧基础信息

---

文件：ads/ads_bs_short_play_report_v3_bak.sql
层级：ads

## CTE 血缘

### CTE: tmp_bs_short_play_report_v3_t1

  [MAIN] `ods.ods_bs_order`  别名 `a`
    用到字段：short_play_id, user_id, dollar, campaign_id, is_test, order_type, order_status, pay_time
    过滤条件：WHERE CAST(a.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= TO_DATE('${date_var}') AND CAST(a.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < TO_DATE('${date_var}' + INTERVAL '1' DAY) AND a.order_status IN (2, 5) AND a.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_user`  别名 `b`
    用到字段：user_id, dollar, device_code
    过滤条件：WHERE CAST(a.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= TO_DATE('${date_var}') AND CAST(a.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < TO_DATE('${date_var}' + INTERVAL '1' DAY) AND a.order_status IN (2, 5) AND a.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_mg_campaign`  别名 `c`
    用到字段：dollar, campaign_id, short_play_id
    过滤条件：WHERE CAST(a.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= TO_DATE('${date_var}') AND CAST(a.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < TO_DATE('${date_var}' + INTERVAL '1' DAY) AND a.order_status IN (2, 5) AND a.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_white_device`  别名 `d`
    用到字段：dollar, device_code, user_id
    过滤条件：WHERE CAST(a.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= TO_DATE('${date_var}') AND CAST(a.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < TO_DATE('${date_var}' + INTERVAL '1' DAY) AND a.order_status IN (2, 5) AND a.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

### CTE: tmp_bs_short_play_report_v3_t2

  [MAIN] `ods.ods_bs_order`
    用到字段：user_id, dollar, campaign_id, is_test, order_type, order_status, pay_time
    过滤条件：WHERE CAST(ods_bs_order.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= TO_DATE('${date_var}') AND CAST(ods_bs_order.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < TO_DATE('${date_var}' + INTERVAL '1' DAY) AND ods_bs_order.order_status IN (2, 5) AND ods_bs_order.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_user`
    用到字段：user_id, dollar, device_code
    过滤条件：WHERE CAST(ods_bs_order.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= TO_DATE('${date_var}') AND CAST(ods_bs_order.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < TO_DATE('${date_var}' + INTERVAL '1' DAY) AND ods_bs_order.order_status IN (2, 5) AND ods_bs_order.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_mg_campaign`
    用到字段：short_play_id, dollar, campaign_id
    过滤条件：WHERE CAST(ods_bs_order.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= TO_DATE('${date_var}') AND CAST(ods_bs_order.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < TO_DATE('${date_var}' + INTERVAL '1' DAY) AND ods_bs_order.order_status IN (2, 5) AND ods_bs_order.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_white_device`  别名 `d`
    用到字段：dollar, device_code, user_id
    过滤条件：WHERE CAST(ods_bs_order.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' >= TO_DATE('${date_var}') AND CAST(ods_bs_order.pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00' < TO_DATE('${date_var}' + INTERVAL '1' DAY) AND ods_bs_order.order_status IN (2, 5) AND ods_bs_order.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

### CTE: tmp_bs_short_play_report_v3_t3

  [MAIN] `ods.ods_bs_subscription_user`
    用到字段：short_play_id, user_id, dollar, campaign_id, is_test, status, create_time
    过滤条件：WHERE TO_DATE(CAST(ods_bs_subscription_user.create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND ods_bs_subscription_user.status IN (1, 2, 5) AND ods_bs_subscription_user.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_user`
    用到字段：user_id, dollar, device_code
    过滤条件：WHERE TO_DATE(CAST(ods_bs_subscription_user.create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND ods_bs_subscription_user.status IN (1, 2, 5) AND ods_bs_subscription_user.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_mg_campaign`
    用到字段：dollar, campaign_id, short_play_id
    过滤条件：WHERE TO_DATE(CAST(ods_bs_subscription_user.create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND ods_bs_subscription_user.status IN (1, 2, 5) AND ods_bs_subscription_user.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_white_device`  别名 `d`
    用到字段：dollar, device_code, user_id
    过滤条件：WHERE TO_DATE(CAST(ods_bs_subscription_user.create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND ods_bs_subscription_user.status IN (1, 2, 5) AND ods_bs_subscription_user.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

### CTE: tmp_bs_short_play_report_v3_t4

  [MAIN] `ods.ods_bs_subscription_user`
    用到字段：user_id, dollar, campaign_id, is_test, status, create_time
    过滤条件：WHERE TO_DATE(CAST(ods_bs_subscription_user.create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND ods_bs_subscription_user.status IN (1, 2, 5) AND ods_bs_subscription_user.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_user`
    用到字段：user_id, dollar, device_code
    过滤条件：WHERE TO_DATE(CAST(ods_bs_subscription_user.create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND ods_bs_subscription_user.status IN (1, 2, 5) AND ods_bs_subscription_user.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_mg_campaign`
    用到字段：short_play_id, dollar, campaign_id
    过滤条件：WHERE TO_DATE(CAST(ods_bs_subscription_user.create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND ods_bs_subscription_user.status IN (1, 2, 5) AND ods_bs_subscription_user.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_white_device`  别名 `d`
    用到字段：dollar, device_code, user_id
    过滤条件：WHERE TO_DATE(CAST(ods_bs_subscription_user.create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND ods_bs_subscription_user.status IN (1, 2, 5) AND ods_bs_subscription_user.is_test = 2 AND (d.device_code IS NULL OR d.user_id IS NULL)

### CTE: tmp_bs_short_play_report_v3_t5

  [MAIN] `ods.ods_mg_campaign`  别名 `hc`
    用到字段：dt, event_id, campaign_id, uid, user_id, country_code, rate, id, event_extra, short_play_id, event_name

  [MAIN] `ods.ods_mg_short_play`  别名 `hsp`
    用到字段：id, short_play_code, dt, event_id, campaign_id, uid, user_id, country_code, rate, event_extra, event_name

  [MAIN] `dwd.dwd_ad_income_rate_1d`  别名 `rate`
    用到字段：dt, event_id, campaign_id, uid, user_id, country_code, ad_unit, rate, id, event_extra, event_name

  [MAIN] `dwd.dwd_app_event_ad_income_1d`
    用到字段：dt, event_id, campaign_id, uid, event_extra, event_name
    过滤条件：WHERE event_name = 'ad_impressions' AND dt = TO_DATE('${date_var}') AND GET_JSON_OBJECT(event_extra, 'ecpm') > 0

  [MAIN] `ods.ods_bs_user`
    用到字段：user_id, country_code, id

### CTE: tmp_bs_short_play_report_v3_t6

  [MAIN] `ods.ods_mg_campaign`  别名 `hc`
    用到字段：short_play_id, dt, event_id, campaign_id, uid, user_id, country_code, id, event_extra, event_name

  [MAIN] `dwd.dwd_ad_income_rate_1d`  别名 `rate`
    用到字段：dt, event_id, campaign_id, uid, user_id, country_code, ad_unit, id, rate, event_extra, event_name

  [MAIN] `dwd.dwd_app_event_ad_income_1d`  别名 `final`
    用到字段：dt, event_id, campaign_id, uid, event_extra, event_name
    过滤条件：WHERE event_name = 'ad_impressions' AND dt = TO_DATE('${date_var}') AND GET_JSON_OBJECT(event_extra, '$.ecpm') > 0

  [MAIN] `ods.ods_bs_user`
    用到字段：user_id, country_code, id

### CTE: tmp_bs_short_play_report_v3_t7

  [MAIN] `ods.ods_mg_campaign`
    用到字段：short_play_id, all_pay, all_ad_income_fix, spend, campaign_id, dt

  [MAIN] `ads.ads_bs_day_report_v3`
    用到字段：all_pay, all_ad_income_fix, spend, campaign_id, dt
    过滤条件：WHERE dt = TO_DATE('${date_var}') AND campaign_id <> ''

## 最终 SELECT 血缘

  [MAIN] `tmp_bs_short_play_report_v3_t1`  别名 `t1`
    用到字段：short_play_id, iap_income_natural, iap_income_other, h5_income_natural, h5_income_other

  [LEFT] `tmp_bs_short_play_report_v3_t2`  别名 `t2`
    用到字段：short_play_id, iap_income_match, h5_income_match
    JOIN ON：t1.short_play_id = t2.short_play_id

  [LEFT] `tmp_bs_short_play_report_v3_t3`  别名 `t3`
    用到字段：short_play_id, subscription_income_natural, subscription_income_other
    JOIN ON：t1.short_play_id = t3.short_play_id

  [LEFT] `tmp_bs_short_play_report_v3_t4`  别名 `t4`
    用到字段：short_play_id, subscription_income_match
    JOIN ON：t1.short_play_id = t4.short_play_id

  [LEFT] `tmp_bs_short_play_report_v3_t5`  别名 `t5`
    用到字段：short_play_id, iaa_income_natural, iaa_income_other
    JOIN ON：t1.short_play_id = t5.short_play_id

  [LEFT] `tmp_bs_short_play_report_v3_t6`  别名 `t6`
    用到字段：short_play_id, iaa_income_match
    JOIN ON：t1.short_play_id = t6.short_play_id

  [LEFT] `tmp_bs_short_play_report_v3_t7`  别名 `t7`
    用到字段：short_play_id, invest_pay_income, invest_ad_income, spend
    JOIN ON：t1.short_play_id = t7.short_play_id

**分组维度**：COALESCE(t1.short_play_id, t2.short_play_id, t3.short_play_id, t4.short_play_id, t5.short_play_id, t6.short_play_id, t7.short_play_id, 0)

**输出指标（聚合）**：
  - `COALESCE(MAX(t2.iap_income_match), 0)` = `COALESCE(MAX(t2.iap_income_match), 0)`
  - `COALESCE(MAX(t1.iap_income_natural), 0)` = `COALESCE(MAX(t1.iap_income_natural), 0)`
  - `COALESCE(MAX(t1.iap_income_other), 0)` = `COALESCE(MAX(t1.iap_income_other), 0)`
  - `COALESCE(MAX(t6.iaa_income_match), 0)` = `COALESCE(MAX(t6.iaa_income_match), 0)`
  - `COALESCE(MAX(t5.iaa_income_natural), 0)` = `COALESCE(MAX(t5.iaa_income_natural), 0)`
  - `COALESCE(MAX(t5.iaa_income_other), 0)` = `COALESCE(MAX(t5.iaa_income_other), 0)`
  - `COALESCE(MAX(t4.subscription_income_match), 0)` = `COALESCE(MAX(t4.subscription_income_match), 0)`
  - `COALESCE(MAX(t3.subscription_income_natural), 0)` = `COALESCE(MAX(t3.subscription_income_natural), 0)`
  - `COALESCE(MAX(t3.subscription_income_other), 0)` = `COALESCE(MAX(t3.subscription_income_other), 0)`
  - `COALESCE(MAX(t2.h5_income_match), 0)` = `COALESCE(MAX(t2.h5_income_match), 0)`
  - `COALESCE(MAX(t1.h5_income_natural), 0)` = `COALESCE(MAX(t1.h5_income_natural), 0)`
  - `COALESCE(MAX(t1.h5_income_other), 0)` = `COALESCE(MAX(t1.h5_income_other), 0)`
  - `COALESCE(MAX(t7.invest_pay_income), 0)` = `COALESCE(MAX(t7.invest_pay_income), 0)`
  - `COALESCE(MAX(t7.invest_ad_income), 0)` = `COALESCE(MAX(t7.invest_ad_income), 0)`
  - `COALESCE(MAX(t7.spend), 0)` = `COALESCE(MAX(t7.spend), 0)`

**全部来源表**：ods.ods_bs_order | ods.ods_bs_user | ods.ods_mg_campaign | ods.ods_bs_white_device | ods.ods_bs_subscription_user | ods.ods_mg_short_play | dwd.dwd_ad_income_rate_1d | dwd.dwd_app_event_ad_income_1d | ads.ads_bs_day_report_v3 | tmp_bs_short_play_report_v3_t1 | tmp_bs_short_play_report_v3_t2 | tmp_bs_short_play_report_v3_t3 | tmp_bs_short_play_report_v3_t4 | tmp_bs_short_play_report_v3_t5 | tmp_bs_short_play_report_v3_t6 | tmp_bs_short_play_report_v3_t7