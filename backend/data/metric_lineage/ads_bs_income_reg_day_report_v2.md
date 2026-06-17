# ads.ads_bs_income_reg_day_report_v2

## 业务说明

**定义**：统计每日用户的广告与内购（含订阅）总收入及修正收入，用于整体营收分析。

**使用场景**：商业化团队和管理层使用，用于监控每日整体营收趋势、评估变现效率及ROI，辅助买量与投放决策。


### 指标含义

- `all_income` — 总收入（内购总额+广告总收益）
- `SUM(all_pay)` — 内购总收入（包含普通订单与订阅）
- `SUM(all_ad_income)` — 广告总收益
- `SUM(all_order)` — 普通订单总收入
- `SUM(all_subscription)` — 订阅总收入
- `SUM(all_subscription_net)` — 订阅净收入（扣除渠道分成等）
- `all_income_fix` — 修正后总收入（内购总额+修正后广告收益）
- `SUM(all_ad_income_fix)` — 修正后广告总收益（结合特定比例调整）
- `SUM(pay_net_amt)` — 内购净收入（扣除渠道分成等）


### 过滤条件含义

- `a.ecpm > 0` → 仅保留产生实际收益的广告曝光数据
- `is_stat_report = 1` → 仅保留需要统计上报的有效广告匹配记录
- `order_status IN (2, 5)` → 筛选已支付或已完成的有效内购订单
- `status IN (1, 2, 5)` → 筛选生效中或已付款的有效订阅记录


### 来源表作用

- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户每日广告收益明细数据
- `dim.dim_user_account_view` — 提供用户国家、注册时间等基础属性
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因与匹配状态信息
- `dim.dim_admob_amt_fix_rate_info` — 提供AdMob广告收益的修正比例参数
- `dim.dim_white_device_view` — 用于识别并过滤内部测试或白名单设备
- `dwm.dwm_trade_user_order_1d` — 提供用户每日内购订单金额数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户每日订阅金额数据

---

文件：ads/ads_bs_income_reg_day_report_v2.sql
层级：ads

## CTE 血缘

### CTE: ad_amt_data

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `a`
    用到字段：dt, ad_unit_id, reg_tm, ecpm, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, campaign_id, is_stat_report
    过滤条件：WHERE a.dt = '${date_var}' AND a.ecpm > 0

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1 /* =1 只保证只会有一条数据 */

### CTE: fix_ad_data

  [MAIN] `ad_amt_data`  别名 `ad`
    用到字段：dt, ad_unit_id, country_code, reg_tm, campaign_id, ad_amt, ad_unt, ad_new_amt, ad_new_unt

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：rate, country_code, dt, ad_unit

### CTE: pay_amt

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, create_time, campaign_id, device_code, dt, pay_net_amt, pay_amt, is_stat_report, order_status, status

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：user_id, campaign_id, device_code, dt, pay_net_amt, pay_amt, is_stat_report, order_status, status

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, is_stat_report
    过滤条件：WHERE is_stat_report = 1 /* =1 只保证只会有一条数据 */

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, dt, pay_net_amt, pay_amt, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, dt, pay_amt, pay_net_amt, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] `fix_ad_data`  别名 `a`
    用到字段：reg_date, dt, country_code, campaign_id, ad_unit_id, reg_tm, ecpm, user_id, dollar, order_dollar, subscription_dollar, subscription_net, pay_net_amt

  [LEFT] `pay_amt`  别名 `b`
    用到字段：reg_date, dt, country_code, campaign_id, user_id, create_time, device_code
    JOIN ON：a.dt = b.dt AND a.reg_date = b.reg_date AND a.campaign_id = b.campaign_id AND a.country_code = b.country_code

**分组维度**：1 / 2 / 3 / 4 / 8

**输出指标（聚合）**：
  - `all_income` = `COALESCE(SUM(all_pay), 0) + COALESCE(SUM(all_ad_income), 0) AS all_income`
  - `SUM(all_pay)` = `SUM(all_pay)`
  - `SUM(all_ad_income)` = `SUM(all_ad_income)`
  - `SUM(all_order)` = `SUM(all_order)`
  - `SUM(all_subscription)` = `SUM(all_subscription)`
  - `SUM(all_subscription_net)` = `SUM(all_subscription_net)`
  - `all_income_fix` = `COALESCE(SUM(all_pay), 0) + COALESCE(SUM(all_ad_income_fix), 0) AS all_income_fix`
  - `SUM(all_ad_income_fix)` = `SUM(all_ad_income_fix)`
  - `SUM(pay_net_amt)` = `SUM(pay_net_amt)`

**全部来源表**：dwm.dwm_ad_user_ad_revenue_1d | dim.dim_user_account_view | dwd.dwd_ad_bs_ad_match_view | ad_amt_data | dim.dim_admob_amt_fix_rate_info | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | fix_ad_data | pay_amt