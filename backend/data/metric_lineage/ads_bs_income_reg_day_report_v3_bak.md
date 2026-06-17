# ads.ads_bs_income_reg_day_report_v3

## 业务说明

**定义**：按用户注册日统计的整体收入（含内购与广告）报表。

**使用场景**：运营和管理层用于追踪不同注册日用户的LTV、内购及广告变现效果，辅助买量ROI评估。


### 指标含义

- `all_income` — 总收入，为总支付金额与总广告收入之和
- `all_pay` — 总支付金额，即用户内购充值总额
- `all_ad_income` — 总广告收入，即用户看广告产生的收益
- `all_order` — 总订单金额或数量，用户普通下单总计
- `all_subscription` — 总订阅金额或数量，用户购买订阅总计
- `all_subscription_net` — 总订阅净收入，扣除渠道费等之后的收入
- `order_user_count` — 下单用户数，产生普通订单的去重用户数
- `subscription_user_count` — 订阅用户数，产生订阅订单的去重用户数
- `all_income_fix` — 修正后总收入，总支付与修正后广告收入之和
- `all_ad_income_fix` — 修正后总广告收入，结合修正比例计算的收入


### 过滤条件含义

- `WHERE NOT c.user_id IN (...) AND NOT c.device_code IN (...)` → 排除内部测试或白名单用户及设备
- `WHERE hel.dt = '${date_var}' AND ecpm > 0` → 排除ecpm为0的无效广告收益数据
- `WHERE NOT campaign_id IS NULL AND campaign_id <> ''` → 仅统计有明确买量计划归因的数据


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供用户买量归因与广告匹配信息
- `dim.dim_user_account_view` — 提供用户注册及基础账户信息
- `dwm.dwm_trade_user_order_1d` — 提供用户每日普通订单交易汇总数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户每日订阅交易汇总数据
- `dim.dim_white_device_view` — 用于识别并排除内部测试设备与用户
- `dim.dim_admob_amt_fix_rate_info` — 提供AdMob广告收入的修正比例
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户每日广告收益汇总数据

---

文件：ads/ads_bs_income_reg_day_report_v3_bak.sql
层级：ads

## CTE 血缘

### CTE: tmp_ads_bs_income_reg_day_report_v3_t1

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `b`
    用到字段：reg_date, dt, dollar, order_dollar, subscription_dollar, pay_net_amt, user_id, country_code, campaign_id, platform, ad_match_id, id, pay_amt, device_code
    过滤条件：WHERE NOT c.user_id IN (SELECT user_id FROM dim.dim_white_device_view) AND NOT c.device_code IN (SELECT device_code FROM dim.dim_white_device_view)

  [MAIN] `dim.dim_user_account_view`  别名 `c`
    用到字段：reg_date, dt, dollar, order_dollar, subscription_dollar, pay_net_amt, user_id, country_code, campaign_id, platform, ad_match_id, device_code, pay_amt
    过滤条件：WHERE NOT c.user_id IN (SELECT user_id FROM dim.dim_white_device_view) AND NOT c.device_code IN (SELECT device_code FROM dim.dim_white_device_view)

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, dt, country_code, campaign_id, platform, ad_match_id, pay_net_amt, pay_amt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, dt, country_code, campaign_id, platform, ad_match_id, pay_amt, pay_net_amt
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dim.dim_white_device_view`
    用到字段：user_id

### CTE: tmp_ads_bs_income_reg_day_report_v3_t2

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `rate`
    用到字段：ad_unit, rate, ecpm, ad_unit_id, dt, country_code, id, user_id, campaign_id

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `hel`
    用到字段：platform, ecpm, ad_unit_id, campaign_id, dt, user_id, country_code, id, ad_match_id
    过滤条件：WHERE hel.dt = '${date_var}' AND ecpm > 0

  [MAIN] `dim.dim_user_account_view`
    用到字段：dt, country_code, user_id

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：id, dt, campaign_id
    过滤条件：WHERE NOT campaign_id IS NULL AND campaign_id <> ''

## 最终 SELECT 血缘

  [MAIN] `tmp_ads_bs_income_reg_day_report_v3_t1`  别名 `t1`
    用到字段：dt, reg_date, country_code, platform, all_pay, campaign_id, all_order, all_subscription, all_subscription_net, order_user_count, subscription_user_count, pay_net_amt

  [OUTER] `tmp_ads_bs_income_reg_day_report_v3_t2`  别名 `t2`
    用到字段：dt, reg_date, country_code, platform, all_ad_income, campaign_id, all_ad_income_fix
    JOIN ON：t1.reg_date = t2.reg_date AND t1.dt AND t2.dt AND COALESCE(t1.country_code, '') = COALESCE(t2.country_code, '') AND COALESCE(t1.campaign_id, '') = COALESCE(t2.campaign_id, '') AND COALESCE(t1.platform, 0) = COALESCE(t2.platform, 0)

**分组维度**：COALESCE(t1.dt, t2.dt) / COALESCE(t1.reg_date, t2.reg_date, '') / COALESCE(t1.country_code, t2.country_code, '') / SUBSTRING(COALESCE(t1.campaign_id, t2.campaign_id, ''), 1, 50) / COALESCE(t1.platform, t2.platform, 0)

**输出指标（聚合）**：
  - `all_income` = `COALESCE(MAX(t1.all_pay), 0) + COALESCE(MAX(t2.all_ad_income), 0) AS all_income`
  - `all_pay` = `MAX(t1.all_pay) AS all_pay`
  - `all_ad_income` = `MAX(t2.all_ad_income) AS all_ad_income`
  - `all_order` = `COALESCE(MAX(t1.all_order), 0) AS all_order`
  - `all_subscription` = `COALESCE(MAX(t1.all_subscription), 0) AS all_subscription`
  - `all_subscription_net` = `COALESCE(MAX(t1.all_subscription_net), 0) AS all_subscription_net`
  - `order_user_count` = `COALESCE(MAX(t1.order_user_count), 0) AS order_user_count`
  - `subscription_user_count` = `COALESCE(MAX(t1.subscription_user_count), 0) AS subscription_user_count`
  - `all_income_fix` = `COALESCE(MAX(t1.all_pay), 0) + COALESCE(MAX(t2.all_ad_income_fix), 0) AS all_income_fix`
  - `all_ad_income_fix` = `COALESCE(MAX(t2.all_ad_income_fix), 0) AS all_ad_income_fix`
  - `pay_net_amt` = `COALESCE(MAX(t1.pay_net_amt), 0) AS pay_net_amt`

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dim.dim_user_account_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dim.dim_white_device_view | dim.dim_admob_amt_fix_rate_info | dwm.dwm_ad_user_ad_revenue_1d | tmp_ads_bs_income_reg_day_report_v3_t1 | tmp_ads_bs_income_reg_day_report_v3_t2