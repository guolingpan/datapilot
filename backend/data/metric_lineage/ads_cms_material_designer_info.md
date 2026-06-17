# ads.ads_cms_material_designer_info

## 业务说明

**定义**：统计各设计师的广告素材每日投放消耗与后端支付转化表现。

**使用场景**：素材团队与优化师使用，用于评估设计师素材的投放ROI，指导素材制作方向及设计师绩效考核。


### 指标含义

- `spend` — 广告素材的每日投放消耗总金额
- `impressions` — 广告素材的每日展现曝光次数
- `clicks` — 广告素材的每日点击次数
- `conversion` — 媒体平台回传的广告转化数
- `pay_cnt` — 广告归因带来的有效订单及首订次数
- `pay_unt` — 广告归因带来的实际支付总金额


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选已支付或已完成的有效订单
- `status IN (1, 2, 5) AND first_subscription = 1` → 筛选状态有效的首次订阅记录
- `is_valid_report_v3 = 1 AND TRIM(campaign_id) <> ''` → 筛选有明确广告计划的有效归因数据
- `del_flag = 0 AND optimizer_short_name <> '' AND NOT optimizer_short_name IS NULL` → 排除已删除或名称为空的设计师


### 来源表作用

- `dwd.dwd_ad_mg_material_daily_report_view` — 提供素材每日基础投放消耗与曝光数据
- `dim.dim_mg_material_view` — 提供素材的制作人及关联短剧信息
- `dim.dim_mg_optimizer_view` — 提供设计师的分组及基础属性信息
- `dwd.dwd_trade_bs_order_view` — 提供单次购买订单的支付金额与状态
- `dwd.dwd_trade_subscription_user_view` — 提供用户首次订阅的支付金额与状态
- `dwd.dwd_ad_bs_ad_match_view` — 用于将后端支付订单归因到具体广告

---

文件：ads/ads_cms_material_designer_info.sql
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
    用到字段：id, material_id, spend, impressions, clicks, conversion, start_time_day, ad_id, ad_channel
    过滤条件：WHERE start_time_day = '${date_var}'

  [LEFT] `dim.dim_mg_material_view`  别名 `c`
    用到字段：producer, short_play_id, id
    JOIN ON：a.material_id = c.id

  [LEFT] `dim.dim_mg_optimizer_view`  别名 `d`
    用到字段：des_group_id, del_flag, optimizer_short_name
    JOIN ON：d.del_flag = 0 AND c.producer = d.optimizer_short_name AND optimizer_short_name <> '' AND NOT optimizer_short_name IS NULL

  [LEFT] `match_pay`
    用到字段：pay_cnt, pay_unt, dt, ad_id
    JOIN ON：a.start_time_day = match_pay.dt AND a.ad_id = match_pay.ad_id

**全部来源表**：dwd.dwd_trade_bs_order_view | dwd.dwd_trade_subscription_user_view | dwd.dwd_ad_bs_ad_match_view | dwd.dwd_ad_mg_material_daily_report_view | dim.dim_mg_material_view | dim.dim_mg_optimizer_view | match_pay