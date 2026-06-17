# ads.ads_bi_ad_daily_report_1d

## 业务说明

**定义**：统计每日广告投放的转化、点击及消耗情况，用于广告效果评估。

**使用场景**：广告投放优化师和运营人员使用，用于监控每日广告ROI、转化成本及素材表现，指导预算分配。


### 指标含义

- `order_amt` — 广告带来的总订单金额
- `subscription_amt` — 广告带来的总订阅金额
- `new_user_order_amt` — 新用户产生的订单金额
- `new_user_subscription_amt` — 新用户产生的订阅金额
- `subscription_net_amt` — 订阅净收入金额（扣除退款等）
- `new_user_subscription_net_amt` — 新用户订阅净收入金额
- `ad_amt` — 广告消耗总金额
- `ad_amt_fix` — 修正后的广告消耗金额
- `order_net_amt` — 订单净收入金额
- `new_user_order_net_amt` — 新用户订单净收入金额
- `is_order_user` — 下单转化用户数
- `is_subscription_user` — 订阅转化用户数
- `is_new_order_user` — 新下单转化用户数
- `is_new_subscription_user` — 新订阅转化用户数


### 过滤条件含义

- `is_valid_report_v3 = 1` → 仅统计V3版本有效的归因上报数据


### 来源表作用

- `ads.ads_wide_user_order_subscrible_ad_1d` — 提供用户订单与订阅的广告归因宽表数据
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告点击与转化的基础匹配明细
- `dim.dim_user_account_view` — 提供用户基础账户维度信息
- `dwd.dwd_ad_mg_click_ad_lp_view` — 提供广告落地页的点击事件明细
- `dwd.dwd_ad_mg_material_daily_report_view` — 提供广告素材维度的每日表现数据
- `dim.dim_mg_video_ad_view` — 提供视频广告的基础维度信息

---

文件：ads/ads_bi_ad_daily_report_1d.sql
层级：ads

## CTE 血缘

### CTE: pay_info

  [MAIN] `ads.ads_wide_user_order_subscrible_ad_1d`  别名 `a`
    用到字段：campaign_id, order_amt, subscription_amt, new_user_order_amt, new_user_subscription_amt, subscription_net_amt, new_user_subscription_net_amt, ad_amt, ad_amt_fix, new_user_ad_amt, new_user_ad_amt_fix, ad_match_id, dt, user_id, order_net_amt, new_user_order_net_amt, is_order_user, is_subscription_user, is_new_order_user, is_new_subscription_user, is_ad_user, is_new_ad_user
    过滤条件：WHERE a.dt = '${date_var}'

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `b`
    用到字段：ad_id, order_amt, subscription_amt, new_user_order_amt, new_user_subscription_amt, subscription_net_amt, new_user_subscription_net_amt, ad_amt, ad_amt_fix, new_user_ad_amt, new_user_ad_amt_fix, id, order_net_amt, new_user_order_net_amt, is_order_user, is_subscription_user, is_new_order_user, is_new_subscription_user, is_ad_user, is_new_ad_user
    过滤条件：WHERE a.dt = '${date_var}'

### CTE: user_info

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：user_id, campaign_id, ad_id, dt, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1

  [MAIN] `dim.dim_user_account_view`
    用到字段：user_id, dt
    过滤条件：WHERE dt = '${date_var}'

### CTE: click_info

  [MAIN] `dwd.dwd_ad_mg_click_ad_lp_view`  别名 `t`
    用到字段：campaign_id, ad_id, dt, event_type
    过滤条件：WHERE t.dt = '${date_var}'

### CTE: material_info

  [MAIN] `dwd.dwd_ad_mg_material_daily_report_view`  别名 `w1`
    用到字段：campaign_id, ad_id, spend, clicks, impressions, start_time_day
    过滤条件：WHERE start_time_day = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t`

  [LEFT] `dim.dim_mg_video_ad_view`  别名 `ad`
    用到字段：ad_group_id, ad_group_name, ad_name, media_type, campaign_id, ad_id
    JOIN ON：t.campaign_id = ad.campaign_id AND t.ad_id = ad.ad_id

**全部来源表**：ads.ads_wide_user_order_subscrible_ad_1d | dwd.dwd_ad_bs_ad_match_view | dim.dim_user_account_view | dwd.dwd_ad_mg_click_ad_lp_view | dwd.dwd_ad_mg_material_daily_report_view | dim.dim_mg_video_ad_view