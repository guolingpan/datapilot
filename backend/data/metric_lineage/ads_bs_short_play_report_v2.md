# ads.ads_bs_short_play_report_v2

## 业务说明

**定义**：统计短剧业务的内购、广告、订阅等各项收入，区分自然与归因量。

**使用场景**：短剧运营与投放人员使用，用于分析各短剧及渠道的收入构成与ROI，优化买量策略。


### 指标含义

- `SUM(iap_income_match)` — 归因到具体投放广告的内购总收入
- `SUM(iap_income_natural)` — 未归因到广告的自然用户内购总收入
- `SUM(iap_income_other)` — 其他渠道或未明确来源的内购总收入
- `SUM(iaa_income_match)` — 归因到具体投放广告的广告变现总收入
- `SUM(iaa_income_natural)` — 未归因到广告的自然用户广告变现总收入
- `SUM(iaa_income_other)` — 其他渠道或未明确来源的广告变现总收入
- `SUM(subscription_income_match)` — 归因到具体投放广告的订阅总收入
- `SUM(subscription_income_natural)` — 未归因到广告的自然用户订阅总收入
- `SUM(subscription_income_other)` — 其他渠道或未明确来源的订阅总收入
- `SUM(h5_income_match)` — 归因到具体投放广告的H5页面总收入


### 过滤条件含义

- `a.ecpm > 0` → 过滤出产生实际价值的有效广告曝光
- `is_stat_report = 1` → 筛选出允许计入统计报表的有效归因数据


### 来源表作用

- `dwm.dwm_ad_user_ad_impressions_1d` — 提供用户维度的广告曝光明细
- `dim.dim_user_account_view` — 提供用户基础属性及国家信息
- `dwd.dwd_ad_mg_admob_income_view` — 提供Admob平台的广告收入明细
- `dim.dim_mg_campaign_info_view` — 提供广告投放系列(Campaign)信息
- `dim.dim_short_play_id_info` — 提供短剧基础信息及编码
- `dwd.dwd_ad_bs_ad_match_view` — 提供用户与广告投放的归因匹配关系
- `dwm.dwm_trade_user_order_1d` — 提供用户内购订单明细
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅订单明细
- `dim.dim_white_device_view` — 用于标识或排除内部测试白名单设备

---

文件：ads/ads_bs_short_play_report_v2.sql
层级：ads

## CTE 血缘

### CTE: real_items

  [MAIN] `dwm.dwm_ad_user_ad_impressions_1d`  别名 `a`
    用到字段：dt, ad_unit_id, ecpm, user_id
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dwd.dwd_ad_mg_admob_income_view`
    用到字段：dt, ad_unit, country, estimated_earnings
    过滤条件：WHERE dt = '${date_var}'

### CTE: iaa_income

  [MAIN] `real_items`
    用到字段：ad_unit_id, real_items, dt, country_code, user_id, campaign_id, is_stat_report

  [MAIN] `dwm.dwm_ad_user_ad_impressions_1d`  别名 `a`
    用到字段：dt, ad_unit_id, user_id, short_play_code, ecpm, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `cp`
    用到字段：campaign_id, user_id, is_stat_report, short_play_id
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_id, short_play_code, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1

### CTE: iaa_match

  [MAIN] `real_items`
    用到字段：ad_unit_id, real_items, dt, country_code, user_id, campaign_id, is_stat_report

  [MAIN] `dwm.dwm_ad_user_ad_impressions_1d`  别名 `a`
    用到字段：dt, ad_unit_id, user_id, ecpm, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `cp`
    用到字段：short_play_id, campaign_id, user_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1

### CTE: pay_info

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：type, user_id, campaign_id, device_code, dt, order_type, short_play_id, pay_amt, is_stat_report

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `cp`
    用到字段：type, short_play_id, campaign_id, user_id, dt, order_type, pay_amt, is_stat_report

  [MAIN] `dim.dim_white_device_view`  别名 `white`
    用到字段：type, user_id, campaign_id, device_code, dt, order_type, short_play_id, pay_amt, is_stat_report

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `a`
    用到字段：dt, user_id, order_type, short_play_id, pay_amt, order_status
    过滤条件：WHERE a.dt >= '${date_var}' AND a.dt < DATE_ADD('${date_var}', '1', 'DAY') AND a.order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `a`
    用到字段：dt, user_id, short_play_id, pay_amt, status
    过滤条件：WHERE a.dt >= '${date_var}' AND a.dt < DATE_ADD('${date_var}', '1', 'DAY') AND a.status IN (1, 2, 5)

### CTE: pay_short

  [MAIN] `pay_info`
    用到字段：dt, short_play_id, pay_amt, order_type, type, campaign_id, cp_short_play_id

### CTE: cp_short

  [MAIN] `pay_info`
    用到字段：dt, cp_short_play_id, pay_amt, order_type, type, campaign_id

### CTE: report

  [MAIN] `ads.ads_bs_day_report_v2`  别名 `report`
    用到字段：dt, all_pay, all_ad_income_fix, spend, campaign_id
    过滤条件：WHERE report.dt = '${date_var}' AND report.campaign_id <> ''

  [MAIN] `ods.ods_mg_campaign`
    用到字段：dt, short_play_id, campaign_id
    过滤条件：WHERE report.dt = '${date_var}' AND report.campaign_id <> ''

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

**分组维度**：1 / 2

**输出指标（聚合）**：
  - `SUM(iap_income_match)` = `SUM(iap_income_match)`
  - `SUM(iap_income_natural)` = `SUM(iap_income_natural)`
  - `SUM(iap_income_other)` = `SUM(iap_income_other)`
  - `SUM(iaa_income_match)` = `SUM(iaa_income_match)`
  - `SUM(iaa_income_natural)` = `SUM(iaa_income_natural)`
  - `SUM(iaa_income_other)` = `SUM(iaa_income_other)`
  - `SUM(subscription_income_match)` = `SUM(subscription_income_match)`
  - `SUM(subscription_income_natural)` = `SUM(subscription_income_natural)`
  - `SUM(subscription_income_other)` = `SUM(subscription_income_other)`
  - `SUM(h5_income_match)` = `SUM(h5_income_match)`
  - `SUM(h5_income_natural)` = `SUM(h5_income_natural)`
  - `SUM(h5_income_other)` = `SUM(h5_income_other)`
  - `SUM(invest_pay_income)` = `SUM(invest_pay_income)`
  - `SUM(invest_ad_income)` = `SUM(invest_ad_income)`
  - `SUM(spend)` = `SUM(spend)`

**全部来源表**：dwm.dwm_ad_user_ad_impressions_1d | dim.dim_user_account_view | dwd.dwd_ad_mg_admob_income_view | real_items | dim.dim_mg_campaign_info_view | dim.dim_short_play_id_info | dwd.dwd_ad_bs_ad_match_view | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | pay_info | ads.ads_bs_day_report_v2 | ods.ods_mg_campaign