# ads.ads_bs_short_play_report_v5

## 业务说明

**定义**：统计短剧业务内购、广告、订阅及H5的各项收入，用于营收分析。

**使用场景**：短剧运营和投放团队使用，用于评估各短剧的变现能力、流量来源结构及投放ROI决策。


### 指标含义

- `iap_income_match` — 归因匹配到投放计划的内购总收入
- `iap_income_natural` — 自然流量用户的内购总收入
- `iap_income_other` — 其他未知来源用户的内购总收入
- `iaa_income_match` — 归因匹配到投放计划的广告变现总收入
- `iaa_income_natural` — 自然流量用户的广告变现总收入
- `iaa_income_other` — 其他未知来源用户的广告变现总收入
- `subscription_income_match` — 归因匹配到投放计划的订阅总收入
- `subscription_income_natural` — 自然流量用户的订阅总收入
- `subscription_income_other` — 其他未知来源用户的订阅总收入
- `h5_income_match` — 归因匹配到投放计划的H5端总收入


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选支付成功的有效订单
- `status IN (1, 2, 5)` → 筛选处于生效状态的订阅记录
- `d.device_code IS NULL OR d.user_id IS NULL` → 排除内部测试白名单设备和用户
- `ecpm > 0` → 筛选产生实际收益的有效广告展示


### 来源表作用

- `dwm.dwm_trade_user_order_1d` — 提供用户内购订单金额数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅金额数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户看广告产生的变现收益
- `dim.dim_user_account_view` — 提供用户账号基础信息
- `dim.dim_mg_campaign_info_view` — 提供广告投放计划归因信息
- `dim.dim_white_device_view` — 用于识别和剔除内部测试设备
- `dim.dim_short_play_id_info` — 提供短剧基础属性信息
- `dim.dim_admob_amt_fix_rate_info` — 提供广告收入的汇率修正比例

---

文件：ads/ads_bs_short_play_report_v5.sql
层级：ads

## CTE 血缘

### CTE: tmp_bs_short_play_report_v5_t1

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dollar, device_code, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.order_status IN (2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `c`
    用到字段：dollar, campaign_id, pay_amt, short_play_id
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.order_status IN (2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：dollar, device_code, user_id, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.order_status IN (2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：pay_amt

### CTE: tmp_bs_short_play_report_v5_t2

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dollar, device_code, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.order_status IN (2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `c`
    用到字段：short_play_id, dollar, campaign_id, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.order_status IN (2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：dollar, device_code, user_id, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.order_status IN (2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：pay_amt

### CTE: tmp_bs_short_play_report_v5_t3

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dollar, device_code, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.status IN (1, 2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `c`
    用到字段：dollar, campaign_id, pay_amt, short_play_id
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.status IN (1, 2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：dollar, device_code, user_id, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.status IN (1, 2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：pay_amt

### CTE: tmp_bs_short_play_report_v5_t4

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dollar, device_code, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.status IN (1, 2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `c`
    用到字段：short_play_id, dollar, campaign_id, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.status IN (1, 2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：dollar, device_code, user_id, pay_amt
    过滤条件：WHERE a.dt = TO_DATE('${date_var}') AND a.status IN (1, 2, 5) AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：pay_amt

### CTE: tmp_bs_short_play_report_v5_t5

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `hc`
    用到字段：dt, country_code, ad_unit_id, short_play_code, campaign_id_v5, user_id, campaign_id, rate, ecpm, short_play_id

  [MAIN] `dim.dim_short_play_id_info`  别名 `hsp`
    用到字段：short_play_id, short_play_code, dt, country_code, ad_unit_id, campaign_id_v5, user_id, rate, ecpm

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `rate`
    用到字段：dt, country_code, ad_unit_id, short_play_code, campaign_id_v5, user_id, ad_unit, rate, ecpm

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, country_code, ad_unit_id, short_play_code, campaign_id_v5, user_id, ecpm
    过滤条件：WHERE dt = TO_DATE('${date_var}') AND ecpm > 0

### CTE: tmp_bs_short_play_report_v5_t6

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `hc`
    用到字段：short_play_id, dt, country_code, short_play_code, campaign_id_v5, user_id, campaign_id, ecpm, ad_unit_id

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `rate`
    用到字段：dt, country_code, short_play_code, campaign_id_v5, user_id, ad_unit, ecpm, ad_unit_id, rate

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `final`
    用到字段：dt, country_code, short_play_code, campaign_id_v5, user_id, ecpm, ad_unit_id
    过滤条件：WHERE dt = TO_DATE('${date_var}') AND ecpm > 0

### CTE: tmp_bs_short_play_report_v5_t7

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `b`
    用到字段：short_play_id, all_pay, all_ad_income_fix, spend, campaign_id, dt

  [MAIN] `ads.ads_bs_day_report_v5`
    用到字段：all_pay, all_ad_income_fix, spend, campaign_id, dt
    过滤条件：WHERE dt = TO_DATE('${date_var}') AND campaign_id <> ''

## 最终 SELECT 血缘

  [MAIN] `tmp_bs_short_play_report_v5_t1`  别名 `t1`
    用到字段：short_play_id, iap_income_natural, iap_income_other, h5_income_natural, h5_income_other

  [LEFT] `tmp_bs_short_play_report_v5_t2`  别名 `t2`
    用到字段：short_play_id, iap_income_match, h5_income_match
    JOIN ON：t1.short_play_id = t2.short_play_id

  [LEFT] `tmp_bs_short_play_report_v5_t3`  别名 `t3`
    用到字段：short_play_id, subscription_income_natural, subscription_income_other
    JOIN ON：t1.short_play_id = t3.short_play_id

  [LEFT] `tmp_bs_short_play_report_v5_t4`  别名 `t4`
    用到字段：short_play_id, subscription_income_match
    JOIN ON：t1.short_play_id = t4.short_play_id

  [LEFT] `tmp_bs_short_play_report_v5_t5`  别名 `t5`
    用到字段：short_play_id, iaa_income_natural, iaa_income_other
    JOIN ON：t1.short_play_id = t5.short_play_id

  [LEFT] `tmp_bs_short_play_report_v5_t6`  别名 `t6`
    用到字段：short_play_id, iaa_income_match
    JOIN ON：t1.short_play_id = t6.short_play_id

  [LEFT] `tmp_bs_short_play_report_v5_t7`  别名 `t7`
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

**全部来源表**：dim.dim_user_account_view | dim.dim_mg_campaign_info_view | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dim.dim_short_play_id_info | dim.dim_admob_amt_fix_rate_info | dwm.dwm_ad_user_ad_revenue_1d | ads.ads_bs_day_report_v5 | tmp_bs_short_play_report_v5_t1 | tmp_bs_short_play_report_v5_t2 | tmp_bs_short_play_report_v5_t3 | tmp_bs_short_play_report_v5_t4 | tmp_bs_short_play_report_v5_t5 | tmp_bs_short_play_report_v5_t6 | tmp_bs_short_play_report_v5_t7