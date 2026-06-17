# ads.ads_bs_natural_user_short_play_stats_v3

## 业务说明

**定义**：统计短剧自然用户的新增、付费及广告变现等核心指标（v3版）。

**使用场景**：供运营和管理层评估自然流量质量与变现能力，辅助制定自然增长和商业化策略。


### 指标含义

- `SUM(all_income)` — 自然用户产生的总收入（含付费与广告）
- `SUM(all_pay)` — 自然用户产生的总内购付费金额
- `SUM(all_ad_income)` — 自然用户产生的总广告变现收入（经修正）
- `SUM(new_user_income)` — 当日新增自然用户产生的总收入
- `SUM(new_user_pay)` — 当日新增自然用户产生的内购付费金额
- `SUM(new_ad_income)` — 当日新增自然用户产生的广告变现收入
- `SUM(new_user_count)` — 当日新增自然用户总数
- `SUM(new_user_pay_count)` — 当日新增自然用户中产生付费的人数
- `SUM(pay_user_count)` — 产生付费的自然用户总人数
- `SUM(all_order)` — 自然用户产生的总订单数量


### 过滤条件含义

- `is_valid_report_v3 = 1 AND NOT campaign_id IS NULL AND campaign_id <> ''` → 筛选v3版规则下的有效买量用户
- `ecpm > 0 AND (campaign_id IS NULL OR campaign_id = '')` → 筛选产生实际收益的自然用户广告收入
- `acc.create_time >= '${date_var}' AND acc.create_time < DATE_ADD('${date_var}', '1', 'DAY')` → 筛选当日注册的新增用户
- `pay.campaign_id IS NULL` → 筛选无买量归因的自然用户付费记录


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因匹配，用于区分买量与自然量
- `dim.dim_user_account_view` — 提供用户基础信息及注册时间
- `dim.dim_admob_amt_fix_rate_info` — 提供Admob广告收入的修正比例
- `dim.dim_short_play_id_info` — 提供短剧基础信息映射
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户每日广告变现收入汇总
- `dwm.dwm_trade_user_order_1d` — 提供用户每日内购订单交易汇总
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户每日订阅交易汇总
- `dim.dim_white_device_view` — 用于排除内部测试或白名单设备

---

文件：ads/ads_bs_natural_user_short_play_stats_v3.sql
层级：ads

## CTE 血缘

### CTE: ad_amtch

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, user_id, campaign_id, cp_channel, cp_short_play_id, cp_invest, cp_campaign_name, cp_account_id, cp_optimizer, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1 /* 注意条件，v3的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> ''

### CTE: natural_ad_fix

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：country_code, user_id, dt, ad_unit_id, ecpm, campaign_id, platform, short_play_code, reg_tm

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, short_play_code, rate, ad_unit, reg_tm

  [MAIN] `dim.dim_short_play_id_info`  别名 `s`
    用到字段：short_play_id, short_play_code, dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, reg_tm

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, short_play_code, reg_tm
    过滤条件：WHERE dt = '${date_var}' AND ecpm > 0 AND (campaign_id IS NULL OR campaign_id = '') /* campaign_id 为空的 */

  [MAIN] `ad_amtch`
    用到字段：user_id, dt

### CTE: nature

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：dt, country_code, short_play_id, platform, user_id, create_time
    过滤条件：WHERE acc.create_time >= '${date_var}' AND acc.create_time < DATE_ADD('${date_var}', '1', 'DAY') AND adm.campaign_id IS NULL

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `adm`
    用到字段：user_id, dt, campaign_id
    过滤条件：WHERE acc.create_time >= '${date_var}' AND acc.create_time < DATE_ADD('${date_var}', '1', 'DAY') AND adm.campaign_id IS NULL

### CTE: t1

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：country_code, platform, rf_subscription_user_id, user_id, dt, device_code, reg_days, short_play_id, ad_match_id, order_status, status, pay_amt, campaign_id
    过滤条件：WHERE pay.campaign_id IS NULL

  [MAIN] `dim.dim_white_device_view`  别名 `white`
    用到字段：rf_subscription_user_id, user_id, dt, device_code, reg_days, short_play_id, ad_match_id, order_status, status, pay_amt, campaign_id
    过滤条件：WHERE pay.campaign_id IS NULL

  [MAIN] `ad_amtch`
    用到字段：user_id, dt

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, short_play_id, ad_match_id, order_status, reg_days, pay_amt, campaign_id
    过滤条件：WHERE dt >= '${date_var}' AND dt < DATE_ADD('${date_var}', '1', 'DAY') AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, short_play_id, ad_match_id, status, reg_days, campaign_id, pay_amt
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

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dim.dim_user_account_view | dim.dim_admob_amt_fix_rate_info | dim.dim_short_play_id_info | dwm.dwm_ad_user_ad_revenue_1d | ad_amtch | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d