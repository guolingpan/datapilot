# ads.ads_interface_short_play_data_td

## 业务说明

**定义**：统计短剧累计观看、完播及付费转化指标，服务于短剧运营分析。

**使用场景**：短剧运营和投放团队使用，用于评估各短剧的吸金能力、用户留存及投放ROI，从而优化短剧内容与投放策略。


### 指标含义

- `chapter_completion_rate` — 完播率（最后一集播放人数 / 总观看人数）
- `chapter_bounce_rate` — 跳出率（1 - 完播率）
- `paying_users_count` — 累计付费用户总数
- `viewer_count` — 累计观看用户总数
- `repeat_paying_uv` — 产生多次付费行为的复购用户数
- `paywall_count` — 观看到付费墙（需付费解锁）的用户数
- `paywall_rate` — 付费墙触达率（触达付费墙人数 / 总观看人数）
- `recharge_rate` — 充值转化率（付费人数 / 总观看人数）
- `arpu` — 单用户平均收入（总充值金额 / 总观看人数）
- `arppu` — 每付费用户平均收入（总充值金额 / 付费人数）


### 过滤条件含义

- `WHERE d.device_code IS NULL AND d.user_id IS NULL` → 排除内部白名单测试用户和设备
- `WHERE dt <= '${date_var}' AND order_status IN (2, 5)` → 筛选支付成功的有效订单
- `WHERE dt <= '${date_var}' AND status IN (1, 2, 5)` → 筛选生效中的有效订阅记录
- `WHERE NOT a.campaign_id IS NULL` → 筛选有关联投放计划的数据
- `WHERE dt <= '${date_var}' AND NOT match_id IS NULL` → 筛选成功匹配归因的新增用户


### 来源表作用

- `dim.dim_user_account_view` — 提供用户账户基础状态信息
- `dim.dim_mg_campaign_info_view` — 提供投放计划与短剧关联信息
- `dim.dim_white_device_view` — 用于识别并过滤内部测试设备
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买订单明细
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅扣费明细
- `ads.ads_wide_user_create_v3_1d` — 提供用户新增与归因匹配信息
- `dim.dim_short_play_id_info` — 提供短剧基础属性信息
- `dim.dim_default_config_view` — 提供系统默认配置参数

---

文件：ads/ads_interface_short_play_data_td.sql
层级：ads

## CTE 血缘

### CTE: pay2

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：pay_cnt, user_id, dt, status, device_code, pay_amt, order_status, campaign_id
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `e`
    用到字段：short_play_code, pay_cnt, campaign_id, dt, user_id, status, pay_amt, order_status
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：pay_cnt, device_code, user_id, dt, status, pay_amt, order_status, campaign_id
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_cnt, pay_amt, order_status, campaign_id
    过滤条件：WHERE dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_cnt, status, pay_amt, campaign_id
    过滤条件：WHERE dt <= '${date_var}' AND status IN (1, 2, 5)

### CTE: base

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `e`
    用到字段：short_play_code, dollar, campaign_id, dt, match_id, user_id, pay_cnt, status, pay_amt, order_status
    过滤条件：WHERE NOT a.campaign_id IS NULL

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, match_id
    过滤条件：WHERE dt <= '${date_var}' AND NOT match_id IS NULL

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_cnt, pay_amt, order_status, campaign_id
    过滤条件：WHERE dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_cnt, status, pay_amt, campaign_id
    过滤条件：WHERE dt <= '${date_var}' AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `main`

  [LEFT] `pay2`
    用到字段：repeat_paying_uv, short_play_code
    JOIN ON：main.drama_id = pay2.short_play_code

  [LEFT] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_name, release_time, short_play_code
    JOIN ON：main.drama_id = sp.short_play_code

  [LEFT] `base`
    用到字段：short_play_code, l0, l3, l7, l14, l30
    JOIN ON：main.drama_id = base.short_play_code

  [LEFT] `dim.dim_default_config_view`  别名 `dc`
    用到字段：config_value, config_type
    JOIN ON：dc.config_type = 'lock_begin'

**输出指标（聚合）**：
  - `chapter_completion_rate` = `COALESCE(ROUND(BITMAP_COUNT(main.last_ep_play_unt) / NULLIF(BITMAP_COUNT(main.viewer_count), 0), 2), 0) AS chapter_completion_rate`
  - `chapter_bounce_rate` = `COALESCE(1 - ROUND(BITMAP_COUNT(main.last_ep_play_unt) / NULLIF(BITMAP_COUNT(main.viewer_count), 0), 2), 0) AS chapter_bounce_rate`
  - `paying_users_count` = `BITMAP_COUNT(main.paying_users_count) AS paying_users_count`
  - `viewer_count` = `BITMAP_COUNT(main.viewer_count) AS viewer_count`
  - `repeat_paying_uv` = `BITMAP_COUNT(pay2.repeat_paying_uv) AS repeat_paying_uv`
  - `paywall_count` = `BITMAP_COUNT(main.paywall_count) AS paywall_count`
  - `paywall_rate` = `COALESCE(ROUND(BITMAP_COUNT(main.paywall_count) / NULLIF(BITMAP_COUNT(main.viewer_count), 0), 2), 0) AS paywall_rate`
  - `recharge_rate` = `COALESCE(ROUND(BITMAP_COUNT(main.paying_users_count) / NULLIF(BITMAP_COUNT(main.viewer_count), 0), 2), 0) AS recharge_rate`
  - `arpu` = `COALESCE(ROUND(main.recharge_amount / NULLIF(BITMAP_COUNT(main.viewer_count), 0), 2), 0) AS arpu`
  - `arppu` = `COALESCE(ROUND(main.recharge_amount / NULLIF(BITMAP_COUNT(main.paying_users_count), 0), 2), 0) AS arppu`
  - `cpi` = `COALESCE(ROUND(main.launch_consumption / NULLIF(BITMAP_COUNT(main.match_unt), 0), 2), 0) AS cpi`
  - `paid_cpa` = `COALESCE(ROUND(main.launch_consumption / NULLIF(BITMAP_COUNT(main.new_user_pay_unt), 0), 2), 0) AS paid_cpa`

**全部来源表**：dim.dim_user_account_view | dim.dim_mg_campaign_info_view | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | ads.ads_wide_user_create_v3_1d | pay2 | dim.dim_short_play_id_info | base | dim.dim_default_config_view