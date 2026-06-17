# ads.ads_cms_material_daily_report

## 业务说明

**定义**：统计每日各广告素材的投放消耗、转化及带来的实际支付情况，用于素材效果评估。

**使用场景**：优化师和素材制作团队使用。用于评估不同素材的ROI、获客成本及转化效果，指导后续素材制作和广告预算分配。


### 指标含义

- `spend` — 广告素材的每日投放总花费
- `impressions` — 广告素材的每日总曝光次数
- `clicks` — 广告素材的每日总点击次数
- `registration` — 广告素材带来的注册用户数
- `app_install` — 广告素材带来的App安装量
- `conversion` — 广告平台回传的转化数
- `pay_unt` — 广告归因带来的实际支付金额或人数


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选已支付或已完成的有效单买订单
- `status IN (1, 2, 5) AND first_subscription = 1` → 筛选有效的首次订阅记录
- `is_valid_report_v3 = 1 AND TRIM(campaign_id) <> ''` → 筛选有明确广告计划的有效归因数据


### 来源表作用

- `dwd.dwd_ad_mg_material_daily_report_view` — 提供素材维度的每日基础投放与转化数据
- `dim.dim_mg_video_ad_view` — 补充广告计划、广告组等层级维度信息
- `dim.dim_mg_material_view` — 补充素材标题、制作人、短剧等内容属性
- `dwd.dwd_trade_bs_order_view` — 提供单买订单的支付数据用于计算后端转化
- `dwd.dwd_trade_subscription_user_view` — 提供订阅订单的支付数据用于计算后端转化
- `dwd.dwd_ad_bs_ad_match_view` — 提供用户与广告的归因匹配关系

---

文件：ads/ads_cms_material_daily_report.sql
层级：ads

## CTE 血缘

### CTE: match_pay

  [MAIN] `dwd.dwd_trade_bs_order_view`
    用到字段：dt, user_id, pay_time, dollar, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwd.dwd_trade_subscription_user_view`
    用到字段：dt, user_id, create_time, real_dollar, first_subscription, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5) AND first_subscription = 1

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, id, user_id, ad_id, create_time, is_valid_report_v3, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1 AND TRIM(campaign_id) <> ''

## 最终 SELECT 血缘

  [MAIN] `dwd.dwd_ad_mg_material_daily_report_view`  别名 `a`
    用到字段：id, ad_channel, material_id, optimizer, spend, cpc, cpm, impressions, clicks, ctr, ads_num, registration, app_install, real_time_app_install, conversion, start_time_day, ad_id
    过滤条件：WHERE start_time_day = '${date_var}'

  [LEFT] `dim.dim_mg_video_ad_view`  别名 `b`
    用到字段：media_material_id, video_create_time, campaign_id, campaign_name, ad_group_id, ad_group_name, ad_id, ad_name
    JOIN ON：a.ad_id = b.ad_id

  [LEFT] `dim.dim_mg_material_view`  别名 `c`
    用到字段：title, cover_id, frame_extraction_cover, video_url, producer, short_play_id, duration, id
    JOIN ON：a.material_id = c.id

  [LEFT] `match_pay`
    用到字段：pay_unt, dt, ad_id
    JOIN ON：a.start_time_day = match_pay.dt AND a.ad_id = match_pay.ad_id

**全部来源表**：dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dwd.dwd_ad_bs_ad_match_view | dwd.dwd_ad_mg_material_daily_report_view | dim.dim_mg_video_ad_view | dim.dim_mg_material_view | match_pay