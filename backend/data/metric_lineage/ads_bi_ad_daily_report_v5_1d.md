# ads.ads_bi_ad_daily_report_1d

## 业务说明

**定义**：统计每日广告投放的点击、转化及收入效果，用于广告ROI分析。

**使用场景**：广告投放师和运营人员使用。用于评估各广告计划和素材的转化效果与ROI，从而优化投放策略和预算分配。


### 指标含义

- `order_amt` — 广告带来的总订单金额
- `subscription_amt` — 广告带来的总订阅金额
- `new_user_order_amt` — 广告带来的新用户订单金额
- `subscription_net_amt` — 广告带来的订阅净收入金额
- `ad_amt` — 广告带来的总金额
- `order_net_amt` — 广告带来的订单净收入金额


### 过滤条件含义

- `is_valid_report_v3 = 1` → 仅统计有效的广告匹配上报数据


### 来源表作用

- `ads.ads_wide_user_order_subscrible_ad_v5_1d` — 提供用户订单与订阅的转化金额数据
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告与用户的匹配及有效触达明细
- `dim.dim_user_account_view` — 提供用户账户基础维度信息
- `dwd.dwd_ad_mg_click_ad_lp_view` — 提供广告落地页的点击行为数据
- `dwd.dwd_ad_mg_material_daily_report_view` — 提供广告素材维度的日常表现数据
- `dim.dim_mg_video_ad_view` — 提供视频广告的基础属性维度

---

文件：ads/ads_bi_ad_daily_report_v5_1d.sql
层级：ads

## CTE 血缘

### CTE: pay_info

  [MAIN] `ads.ads_wide_user_order_subscrible_ad_v5_1d`  别名 `a`
    用到字段：campaign_id_v5, order_amt, subscription_amt, new_user_order_amt, new_user_subscription_amt, subscription_net_amt, new_user_subscription_net_amt, ad_amt, ad_amt_fix, new_user_ad_amt, new_user_ad_amt_fix, ad_match_id, dt, user_id, order_net_amt, new_user_order_net_amt, is_order_user, is_subscription_user, is_new_order_user, is_new_subscription_user, is_ad_user, is_new_ad_user
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `b`
    用到字段：ad_id, order_amt, subscription_amt, new_user_order_amt, new_user_subscription_amt, subscription_net_amt, new_user_subscription_net_amt, ad_amt, ad_amt_fix, new_user_ad_amt, new_user_ad_amt_fix, id, order_net_amt, new_user_order_net_amt, is_order_user, is_subscription_user, is_new_order_user, is_new_subscription_user, is_ad_user, is_new_ad_user
    过滤条件：WHERE a.dt = '${date_var}'

### CTE: user_info

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id_v5, ad_id, dt, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1

  [MAIN] `dim.dim_user_account_view`
    用到字段：user_id, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: click_info

  [MAIN] `dwd.dwd_ad_mg_click_ad_lp_view`  别名 `t`
    用到字段：campaign_id_v5, ad_id, dt, event_type
    过滤条件：WHERE t.dt = '${date_var}'

### CTE: material_info

  [MAIN] `dwd.dwd_ad_mg_material_daily_report_view`  别名 `w1`
    用到字段：campaign_id_v5, ad_id, spend, clicks, impressions, start_time_day
    过滤条件：WHERE start_time_day = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`

  [LEFT] `dim.dim_mg_video_ad_view`  别名 `ad`
    用到字段：ad_group_id, ad_group_name, ad_name, media_type, campaign_id_v5, ad_id
    JOIN ON：t.campaign_id_v5 = ad.campaign_id_v5 AND t.ad_id = ad.ad_id

**全部来源表**：ads.ads_wide_user_order_subscrible_ad_v5_1d | dwd.dwd_ad_bs_ad_match_view | dim.dim_user_account_view | dwd.dwd_ad_mg_click_ad_lp_view | dwd.dwd_ad_mg_material_daily_report_view | dim.dim_mg_video_ad_view