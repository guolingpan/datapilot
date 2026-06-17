# ads.ads_bs_short_play_report_v2_bak

## 业务说明

**定义**：按短剧统计各类变现收入与投放消耗的综合报表备份。

**使用场景**：短剧运营和投放团队使用，用于评估单部短剧的ROI、各渠道收入占比及投放效果，指导买量策略。


### 指标含义

- `SUM(iap_income_match)` — 短剧买量带来的内购总收入
- `SUM(iap_income_natural)` — 短剧自然流量带来的内购总收入
- `SUM(iap_income_other)` — 短剧其他来源的内购总收入
- `SUM(iaa_income_match)` — 短剧买量带来的广告变现总收入
- `SUM(iaa_income_natural)` — 短剧自然流量带来的广告变现总收入
- `SUM(iaa_income_other)` — 短剧其他来源的广告变现总收入
- `SUM(subscription_income_match)` — 短剧买量带来的订阅总收入
- `SUM(subscription_income_natural)` — 短剧自然流量带来的订阅总收入
- `SUM(subscription_income_other)` — 短剧其他来源的订阅总收入
- `SUM(h5_income_match)` — 短剧买量带来的H5端总收入
- `SUM(h5_income_natural)` — 短剧自然流量带来的H5端总收入
- `SUM(h5_income_other)` — 短剧其他来源的H5端总收入
- `SUM(invest_pay_income)` — 短剧投资产生的付费总收入
- `SUM(invest_ad_income)` — 短剧投资产生的广告总收入
- `SUM(spend)` — 短剧的买量投放总消耗


### 来源表作用

- `t` — 提供短剧各渠道收入与消耗的基础数据

---

文件：ads/ads_bs_short_play_report_v2_bak.sql
层级：ads


## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`

**分组维度**：short_play_id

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

**全部来源表**：