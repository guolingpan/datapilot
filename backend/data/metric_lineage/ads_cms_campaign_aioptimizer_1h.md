# ads.ads_cms_campaign_aioptimizer_1h

## 业务说明

**定义**：统计广告计划小时级消耗与收入，用于AI自动优化投放策略。

**使用场景**：投放优化师和AI出价算法使用。用于实时监控小时级广告投放ROI和成本，及时调整出价与预算策略。


### 指标含义

- `spend` — 广告投放消耗金额（按小时汇总）
- `clicks` — 广告点击次数
- `impressions` — 广告曝光次数
- `dollar` — 用户充值或订阅带来的实际收入金额


### 过滤条件含义

- `is_valid_report_v3 = 1` → 仅统计V3版本的有效归因数据
- `order_status IN (2, 5)` → 仅统计已支付或已完成的有效订单
- `status IN (1, 2, 5)` → 仅统计生效中或已完成的有效订阅
- `event_name = 'ad_revenue'` → 仅筛选广告变现收入事件


### 来源表作用

- `dwd.dwd_ad_mg_material_daily_report_view` — 提供广告计划的曝光、点击和消耗数据
- `dwd.dwd_ad_bs_ad_match_view` — 提供用户与广告计划的归因匹配关系
- `dim.dim_user_account_view` — 提供用户的国家、平台等基础属性
- `dwd.dwd_trade_bs_order_view` — 提供用户的内购充值订单收入数据
- `dwd.dwd_trade_subscription_user_view` — 提供用户的订阅收入数据
- `dwd.dwd_flow_app_event_all_view` — 提供应用内广告变现事件数据
- `dim.dim_admob_amt_fix_rate_info` — 提供广告变现的汇率或固定收益配置
- `dim.dim_mg_campaign_info_view` — 提供广告计划的基础维度信息
- `dim.dim_short_play_info_view` — 提供关联的短剧维度信息

---

文件：ads/ads_cms_campaign_aioptimizer_1h.sql
层级：ads

## CTE 血缘

### CTE: cost

  [MAIN] `dwd.dwd_ad_mg_material_daily_report_view`  别名 `w1`
    用到字段：create_time, campaign_id, ad_id, spend, clicks, impressions, start_time_day
    过滤条件：WHERE start_time_day = '${date_var}'

### CTE: user_info1

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, ad_id, create_time, dt, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1

  [MAIN] `dim.dim_user_account_view`
    用到字段：user_id, create_time, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: user_info2

  [MAIN] `user_info1`  别名 `a`
    用到字段：hour, campaign_id, ad_id, user_id

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：platform, country_code, user_id

### CTE: all_income1

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `t2`
    用到字段：ecpm, ad_unit, id, user_id, campaign_id, ad_id, create_time, create_time2, rate, dt, event_extra, country_code, app_version, event_name, is_valid_report_v3

  [MAIN] `dwd.dwd_trade_bs_order_view`  别名 `a`
    用到字段：platform, user_id, create_time, campaign_id, country_code, dollar, ad_match_id, dt, order_status
    过滤条件：WHERE a.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `b`
    用到字段：ad_id, id, order_status
    过滤条件：WHERE a.dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `a`
    用到字段：platform, user_id, create_time, campaign_id, country_code, real_dollar, ad_match_id, dt, status
    过滤条件：WHERE a.dt = '${date_var}' AND status IN (1, 2, 5)

  [MAIN] `dwd.dwd_flow_app_event_all_view`
    用到字段：event_extra, app_version, dt, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'ad_revenue'

### CTE: all_income2

  [MAIN] `all_income1`  别名 `a`
    用到字段：hour, campaign_id, ad_id, country_code, platform, pay_amt, user_id

  [MAIN] `user_info1`
    用到字段：user_id

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：cost

  [LEFT] `dim.dim_mg_video_ad_view`  别名 `ad`
    用到字段：ad_group_id, ad_group_name, ad_name, campaign_id, ad_id
    JOIN ON：a.campaign_id = ad.campaign_id AND a.ad_id = ad.ad_id

  [LEFT] `dim.dim_mg_campaign_info_view`  别名 `cam`
    用到字段：account_id, short_play_code, campaign_id, short_play_id
    JOIN ON：a.campaign_id = cam.campaign_id

  [LEFT] `dim.dim_short_play_info_view`  别名 `s`
    用到字段：language_code, language_name, short_play_id
    JOIN ON：cam.short_play_id = s.short_play_id

**全部来源表**：dwd.dwd_ad_mg_material_daily_report_view | dwd.dwd_ad_bs_ad_match_view | dim.dim_user_account_view | user_info1 | dim.dim_admob_amt_fix_rate_info | dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dwd.dwd_flow_app_event_all_view | all_income1 | dim.dim_mg_video_ad_view | dim.dim_mg_campaign_info_view | dim.dim_short_play_info_view