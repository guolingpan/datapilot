# ads.ads_wide_short_play_base_data_1d

## 业务说明

**定义**：短剧基础业务日级宽表，统计各短剧的广告投放、用户充值与订阅收益情况。

**使用场景**：供运营和投放团队使用，用于评估短剧ROI、广告变现效率及用户付费转化，指导投放策略。


### 指标含义

- `pay_cnt` — 统计周期内的用户成功支付次数总和
- `pay_amt` — 统计周期内的用户成功支付总金额


### 过滤条件含义

- `is_valid_report_v3 = 1 AND NOT campaign_id IS NULL AND campaign_id <> ''` → 筛选v3规则有效且有关联广告计划的数据
- `d.device_code IS NULL AND d.user_id IS NULL` → 排除内部测试白名单设备和用户
- `order_status IN (2, 5)` → 筛选支付成功或已完成的有效订单
- `status IN (1, 2, 5)` → 筛选处于生效或成功状态的订阅记录
- `ecpm > 0` → 筛选产生实际收益的有效广告曝光


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因与计划匹配明细
- `dim.dim_user_account_view` — 提供用户账户基础属性信息
- `dim.dim_mg_campaign_info_view` — 提供广告计划维度基础信息
- `dim.dim_white_device_view` — 用于标识和剔除内部测试数据
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买或充值订单数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户周期性订阅行为数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户观看广告产生的变现收益
- `dim.dim_short_play_id_info` — 提供短剧基础信息作为主维度
- `dim.dim_admob_amt_fix_rate_info` — 提供广告收益汇率转换或修正比例

---

文件：ads/ads_wide_short_play_base_data_1d.sql
层级：ads

## CTE 血缘

### CTE: ad_amtch

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, user_id, campaign_id, cp_channel, cp_short_play_id, cp_invest, cp_campaign_name, cp_account_id, cp_optimizer, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1 /* 注意条件，v3的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> ''

### CTE: pay_date

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, dt, short_play_id, pay_cnt, platform, status, device_code, pay_amt, order_status, campaign_id
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `e`
    用到字段：channel, short_play_id, campaign_id, user_id, dt, pay_cnt, platform, status, pay_amt, order_status
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：user_id, dt, device_code, short_play_id, pay_cnt, platform, status, pay_amt, order_status, campaign_id
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `ad_amtch`
    用到字段：user_id, dt

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, short_play_id, pay_cnt, platform, pay_amt, order_status, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, short_play_id, pay_cnt, platform, status, pay_amt, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 5)

### CTE: ad_amt

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：country_code, user_id, dt, ad_unit_id, ecpm, campaign_id, platform, short_play_code, reg_tm

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, short_play_code, rate, ad_unit, reg_tm

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `d`
    用到字段：channel, short_play_id, campaign_id, dt, user_id, ad_unit_id, ecpm, country_code, platform, short_play_code, reg_tm

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, short_play_code, reg_tm
    过滤条件：WHERE dt = '${date_var}' AND ecpm > 0

  [MAIN] `ad_amtch`
    用到字段：user_id, dt

### CTE: total_data

  [MAIN] `ad_amt`  别名 `a`
    用到字段：dt, country_code, platform, channel, ad_short_play_id, new_ad_amt, ad_amt, campaign_id
    过滤条件：WHERE NOT campaign_id IS NULL

  [MAIN] `dim.dim_short_play_id_info`  别名 `b`
    用到字段：short_play_id, short_play_code
    过滤条件：WHERE a.campaign_id IS NULL

  [MAIN] `pay_date`  别名 `a`
    用到字段：dt, country_code, platform, short_play_id, iap_amt, sub_amt, iap_pay_cnt, iap_pay_unt, new_iap_pay_unt, sub_pay_cnt, sub_pay_unt, new_sub_pay_unt, campaign_id, new_iap_amt, new_sub_amt
    过滤条件：WHERE campaign_id IS NULL

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`

  [LEFT] `dim.dim_short_play_id_info`  别名 `c`
    用到字段：short_play_name, fst_language_code, fst_language_name, release_time, short_play_name_alias, class_id, sub_class_id, class_name, sub_class_name, total_episodes, short_play_type, content_type, short_play_code, short_play_id, user_id, dt
    JOIN ON：a.short_play_id = c.short_play_id

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dim.dim_user_account_view | dim.dim_mg_campaign_info_view | dim.dim_white_device_view | ad_amtch | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dim.dim_admob_amt_fix_rate_info | dwm.dwm_ad_user_ad_revenue_1d | ad_amt | dim.dim_short_play_id_info | pay_date