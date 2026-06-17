# ads.ads_cms_material_designer_info_v5

## 业务说明

**定义**：统计每日各素材及设计师的广告投放与归因支付数据，用于评估素材ROI。

**使用场景**：优化师和管理层使用，分析各设计师素材的投放花费、转化及带来的实际支付收益，以指导素材制作和投放策略。


### 指标含义

- `spend` — 广告投放总花费金额
- `impressions` — 广告在媒体端的总展现次数
- `clicks` — 广告在媒体端的总点击次数
- `conversion` — 媒体端回传的广告转化数量
- `pay_cnt` — 广告归因带来的有效支付订单数（含单买和首订）
- `pay_unt` — 广告归因带来的有效支付总金额


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选已支付成功的单买订单
- `status IN (1, 2, 5) AND first_subscription = 1` → 筛选有效的首次订阅订单
- `is_valid_report_v5 = 1 AND TRIM(campaign_id) <> ''` → 筛选有效的广告归因匹配记录
- `del_flag = 0 AND optimizer_short_name <> ''` → 筛选状态正常且名称有效的设计师


### 来源表作用

- `dwd.dwd_ad_mg_material_daily_report_view` — 提供每日素材维度的基础广告投放数据
- `dim.dim_mg_material_view` — 提供素材的制作人及关联短剧信息
- `dim.dim_mg_optimizer_view` — 提供制作人所属的设计师分组信息
- `dwd.dwd_trade_bs_order_view` — 提供单买订单的支付金额用于归因计算
- `dwd.dwd_trade_subscription_user_view` — 提供首次订阅订单的金额用于归因计算
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告点击与用户订单的归因匹配关系

---

文件：ads/ads_cms_material_designer_info_v5.sql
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
    用到字段：dt, id, user_id, ad_id, create_time, is_valid_report_v5, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v5 = 1 AND TRIM(campaign_id) <> ''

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