# ads.ads_bs_natural_user_short_play_stats_research_v3

## 业务说明

**定义**：统计短剧自然量用户的充值与广告变现情况，用于自然流量价值分析。

**使用场景**：运营和管理层使用，用于评估短剧自然流量的变现能力（内购+广告），指导内容运营与增长策略。


### 指标含义

- `SUM(all_income)` — 自然量用户产生的总收入（含充值与广告）
- `SUM(all_pay)` — 自然量用户产生的总充值金额
- `SUM(all_ad_income)` — 自然量用户产生的总广告变现收入
- `SUM(new_user_income)` — 当日新增自然量用户的总收入
- `SUM(new_user_pay)` — 当日新增自然量用户的充值金额
- `SUM(new_ad_income)` — 当日新增自然量用户的广告变现收入
- `SUM(new_user_count)` — 当日新增自然量用户总数
- `SUM(new_user_pay_count)` — 当日新增自然量用户中发生付费的人数
- `SUM(pay_user_count)` — 产生付费行为的自然量用户总数
- `SUM(all_order)` — 自然量用户产生的总订单笔数


### 过滤条件含义

- `ecpm > 0 AND (campaign_id IS NULL OR campaign_id = '')` → 筛选产生实际价值的自然量广告收入
- `acc.create_time >= '${date_var}' AND acc.create_time < DATE_ADD(...)` → 筛选注册时间为当天的首日新增用户
- `pay.campaign_id IS NULL` → 筛选无广告归因的自然量用户


### 来源表作用

- `ads.ads_bs_day_report_v3` — 提供大盘广告收入修正比例参考
- `dim.dim_user_account_view` — 提供用户账号基础信息与注册时间
- `dim.dim_admob_amt_fix_rate_info` — 提供广告收入的修正汇率或比例
- `dim.dim_short_play_id_info` — 提供短剧ID与基本属性映射
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户维度的广告变现收入明细
- `ads.ads_wide_user_create_v3_1d` — 提供用户新增与归因宽表信息
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因匹配明细
- `dwm.dwm_trade_user_order_research_view` — 提供用户单次购买订单明细
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅扣费明细

---

文件：ads/ads_bs_natural_user_short_play_stats_research_v3.sql
层级：ads

## CTE 血缘

### CTE: ad_fix

  [MAIN] `ads.ads_bs_day_report_v3`
    用到字段：new_ad_income_fix, all_ad_income_fix, dt, new_unt, dau
    过滤条件：WHERE dt = '${date_var}'

### CTE: natural_ad_fix

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：user_id, dt, ad_unit_id, ecpm, campaign_id, country_code, platform, short_play_code, reg_tm, match_id

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, short_play_code, ad_unit, reg_tm, match_id, rate

  [MAIN] `dim.dim_short_play_id_info`  别名 `s`
    用到字段：short_play_id, short_play_code, dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, reg_tm, match_id

  [MAIN] `ad_fix`
    用到字段：new_rate, dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, short_play_code, normal_rate, reg_tm, match_id

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, short_play_code, reg_tm
    过滤条件：WHERE dt = '${date_var}' AND ecpm > 0 AND (campaign_id IS NULL OR campaign_id = '') /* campaign_id 为空的 */

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, country_code, platform, user_id, match_id
    过滤条件：WHERE dt = '${date_var}'

### CTE: nature

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：dt, country_code, short_play_id, platform, user_id, create_time
    过滤条件：WHERE acc.create_time >= '${date_var}' AND acc.create_time < DATE_ADD('${date_var}', '1', 'DAY') AND adm.campaign_id IS NULL

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `adm`
    用到字段：user_id, dt, campaign_id
    过滤条件：WHERE acc.create_time >= '${date_var}' AND acc.create_time < DATE_ADD('${date_var}', '1', 'DAY') AND adm.campaign_id IS NULL

### CTE: t1

  [MAIN] `ads.ads_wide_user_create_v3_1d`  别名 `adm`
    用到字段：country_code, platform, rf_subscription_user_id, dt, user_id, short_play_id, ad_match_id, order_status, status, match_id, pay_amt, campaign_id
    过滤条件：WHERE pay.campaign_id IS NULL

  [MAIN] `dwm.dwm_trade_user_order_research_view`
    用到字段：dt, user_id, short_play_id, ad_match_id, order_status, pay_amt, campaign_id
    过滤条件：WHERE dt >= '${date_var}' AND dt < DATE_ADD('${date_var}', '1', 'DAY') AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, short_play_id, ad_match_id, status, campaign_id, pay_amt
    过滤条件：WHERE dt >= '${date_var}' AND dt < DATE_ADD('${date_var}', '1', 'DAY') AND status IN (1, 2, 4, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t2`

**分组维度**：1 / 2 / 3 / 4

**输出指标（聚合）**：
  - `SUM(all_income)` = `SUM(all_income)`
  - `SUM(all_pay)` = `SUM(all_pay)`
  - `SUM(all_ad_income)` = `SUM(all_ad_income)`
  - `SUM(new_user_income)` = `SUM(new_user_income)`
  - `SUM(new_user_pay)` = `SUM(new_user_pay)`
  - `SUM(new_ad_income)` = `SUM(new_ad_income)`
  - `SUM(new_user_count)` = `SUM(new_user_count)`
  - `SUM(new_user_pay_count)` = `SUM(new_user_pay_count)`
  - `SUM(pay_user_count)` = `SUM(pay_user_count)`
  - `SUM(all_order)` = `SUM(all_order)`
  - `SUM(all_subscription)` = `SUM(all_subscription)`
  - `SUM(new_user_order)` = `SUM(new_user_order)`
  - `SUM(new_user_subscription)` = `SUM(new_user_subscription)`
  - `SUM(order_user_count)` = `SUM(order_user_count)`
  - `SUM(subscription_user_count)` = `SUM(subscription_user_count)`
  - `SUM(new_user_order_count)` = `SUM(new_user_order_count)`
  - `SUM(new_user_subscription_count)` = `SUM(new_user_subscription_count)`
  - `SUM(all_income_fix)` = `SUM(all_income_fix)`
  - `SUM(all_ad_income_fix)` = `SUM(all_ad_income_fix)`
  - `SUM(new_user_income_fix)` = `SUM(new_user_income_fix)`
  - `SUM(new_ad_income_fix)` = `SUM(new_ad_income_fix)`
  - `SUM(subscription_refund_count)` = `SUM(subscription_refund_count)`
  - `SUM(new_user_subscription_refund_count)` = `SUM(new_user_subscription_refund_count)`
  - `BITMAP_UNION(new_unt)` = `BITMAP_UNION(new_unt)`
  - `BITMAP_UNION(pay_unt)` = `BITMAP_UNION(pay_unt)`
  - `BITMAP_UNION(order_unt)` = `BITMAP_UNION(order_unt)`
  - `BITMAP_UNION(subscription_unt)` = `BITMAP_UNION(subscription_unt)`
  - `BITMAP_UNION(new_pay_unt)` = `BITMAP_UNION(new_pay_unt)`
  - `BITMAP_UNION(new_order_unt)` = `BITMAP_UNION(new_order_unt)`
  - `BITMAP_UNION(new_subscription_unt)` = `BITMAP_UNION(new_subscription_unt)`
  - `BITMAP_UNION(refund_unt)` = `BITMAP_UNION(refund_unt)`
  - `BITMAP_UNION(new_refund_unt)` = `BITMAP_UNION(new_refund_unt)`

**全部来源表**：ads.ads_bs_day_report_v3 | dim.dim_user_account_view | dim.dim_admob_amt_fix_rate_info | dim.dim_short_play_id_info | ad_fix | dwm.dwm_ad_user_ad_revenue_1d | ads.ads_wide_user_create_v3_1d | dwd.dwd_ad_bs_ad_match_view | dwm.dwm_trade_user_order_research_view | dwm.dwm_trade_user_subscribe_1d