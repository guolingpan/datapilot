# ads.ads_interface_short_play_data_1d

## 业务说明

**定义**：统计短剧维度的每日核心业务指标，面向短剧投放与运营分析场景。

**使用场景**：投放优化师和运营人员使用。用于评估短剧吸金能力、用户留存及买量成本，以优化投放策略和内容运营。


### 指标含义

- `paywall_rate` — 付费墙展示率，即付费墙展示人数除以总观看人数
- `recharge_rate` — 充值率，即充值人数除以总观看人数
- `arpu` — 活跃用户平均收入，即总充值金额除以总观看人数
- `arppu` — 付费用户平均收入，即总充值金额除以总充值人数
- `chapter_completion_rate` — 完播率，即观看最后一集人数除以总观看人数
- `chapter_bounce_rate` — 弃剧率，即1减去完播率
- `cpi` — 单用户获取成本，即总消耗金额除以归因匹配人数
- `paid_cpa` — 单付费用户获取成本，即总消耗金额除以新增付费人数


### 过滤条件含义

- `event_name = 'recharge_show'` → 仅筛选充值面板展示事件
- `is_valid_report_v3 = 1 AND NOT cam` → 筛选符合v3规则的有效归因数据
- `user_type = 1` → 仅筛选新用户数据


### 来源表作用

- `dwm.dwm_ad_advert_place_cost_1d` — 提供广告计划维度的消耗金额
- `dim.dim_mg_campaign_info_view` — 提供广告计划与短剧的关联关系
- `dwd.dwd_ad_mg_material_daily_report_view` — 提供素材维度的每日投放数据
- `dim.dim_mg_material_view` — 提供素材基础信息
- `dim.dim_short_play_id_info` — 提供短剧基础信息及总集数
- `dwm.dwm_watch_user_reel_play_1d` — 提供用户观看短剧的播放明细
- `dwm.dwm_trade_user_recharge_show_1d` — 提供用户触发充值面板的明细
- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因匹配明细
- `ads.ads_wide_short_play_base_data_1d` — 提供短剧维度的基础支付数据
- `dim.dim_default_config_view` — 提供系统默认配置参数

---

文件：ads/ads_interface_short_play_data_1d.sql
层级：ads

## CTE 血缘

### CTE: ad_advert

  [MAIN] `dwm.dwm_ad_advert_place_cost_1d`  别名 `a`
    用到字段：dt, campaign_id
    过滤条件：WHERE a.dt <= '${date_var}'

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `b`
    用到字段：short_play_code, campaign_id, dt
    过滤条件：WHERE a.dt <= '${date_var}'

### CTE: material

  [MAIN] `dwd.dwd_ad_mg_material_daily_report_view`  别名 `a`
    用到字段：start_time_day, material_id
    过滤条件：WHERE start_time_day = '${date_var}'

  [MAIN] `dim.dim_mg_material_view`  别名 `c`
    用到字段：id, short_play_id, start_time_day
    过滤条件：WHERE start_time_day = '${date_var}'

  [MAIN] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_code, short_play_id, start_time_day
    过滤条件：WHERE start_time_day = '${date_var}'

### CTE: reel_play

  [MAIN] `dwm.dwm_watch_user_reel_play_1d`  别名 `rp`
    用到字段：dt, short_play_code, user_id, episode
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_code, dt, user_id, episode, total_episodes
    过滤条件：WHERE dt = '${date_var}'

### CTE: recharge_show

  [MAIN] `dwm.dwm_trade_user_recharge_show_1d`
    用到字段：dt, short_play_code, user_id, event_name
    过滤条件：WHERE dt = '${date_var}' AND event_name = 'recharge_show'

### CTE: ad_match

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, cp_short_play_code, user_id, campaign_id, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1 /* 注意条件，v3的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> ''

### CTE: pay1

  [MAIN] `ads.ads_wide_short_play_base_data_1d`
    用到字段：dt, short_play_code, cost_amt, user_type, iap_amt, sub_amt, iap_pay_cnt, sub_pay_cnt, iap_pay_unt, sub_pay_unt
    过滤条件：WHERE dt = '${date_var}' AND user_type = 1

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
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_cnt, status, pay_amt, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

### CTE: new_user_pay

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `e`
    用到字段：short_play_code, dollar, user_id, campaign_id, dt, match_id, pay_cnt, status, pay_amt, order_status
    过滤条件：WHERE NOT a.campaign_id IS NULL

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, match_id
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_cnt, pay_amt, order_status, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_cnt, status, pay_amt, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `t1`

  [LEFT] `dim.dim_short_play_id_info`  别名 `sp`
    用到字段：short_play_name, release_time, short_play_code, short_play_id, total_episodes
    JOIN ON：t1.short_play_code = sp.short_play_code

  [LEFT] `dim.dim_default_config_view`  别名 `dc`
    用到字段：config_value, config_type
    JOIN ON：dc.config_type = 'lock_begin'

**输出指标（聚合）**：
  - `paywall_rate` = `ROUND(BITMAP_COUNT(t1.paywall_count) / NULLIF(BITMAP_COUNT(t1.viewer_count), 0), 2) AS paywall_rate`
  - `recharge_rate` = `ROUND(BITMAP_COUNT(t1.pay_unt) / NULLIF(BITMAP_COUNT(t1.viewer_count), 0), 2) AS recharge_rate`
  - `arpu` = `ROUND(t1.pay_amt / NULLIF(BITMAP_COUNT(t1.viewer_count), 0), 2) AS arpu`
  - `arppu` = `ROUND(t1.pay_amt / NULLIF(BITMAP_COUNT(t1.pay_unt), 0), 2) AS arppu`
  - `chapter_completion_rate` = `ROUND(BITMAP_COUNT(t1.last_ep_play_unt) / NULLIF(BITMAP_COUNT(t1.viewer_count), 0), 2) AS chapter_completion_rate`
  - `chapter_bounce_rate` = `1 - ROUND(BITMAP_COUNT(t1.last_ep_play_unt) / NULLIF(BITMAP_COUNT(t1.viewer_count), 0), 2) AS chapter_bounce_rate`
  - `cpi` = `ROUND(t1.cost_amt / NULLIF(BITMAP_COUNT(match_unt), 0), 2) AS cpi`
  - `paid_cpa` = `ROUND(t1.cost_amt / NULLIF(BITMAP_COUNT(new_user_pay_unt), 0), 2) AS paid_cpa`

**全部来源表**：dwm.dwm_ad_advert_place_cost_1d | dim.dim_mg_campaign_info_view | dwd.dwd_ad_mg_material_daily_report_view | dim.dim_mg_material_view | dim.dim_short_play_id_info | dwm.dwm_watch_user_reel_play_1d | dwm.dwm_trade_user_recharge_show_1d | dwd.dwd_ad_bs_ad_match_view | ads.ads_wide_short_play_base_data_1d | dim.dim_user_account_view | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | ads.ads_wide_user_create_v3_1d | dim.dim_default_config_view