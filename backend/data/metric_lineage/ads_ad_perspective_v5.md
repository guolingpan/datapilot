# ads.ads_ad_perspective_v5

## 业务说明

**定义**：统计广告投放视角下的新增、活跃、充值与变现数据，用于ROI评估。

**使用场景**：投放优化师和运营人员使用，用于评估各广告计划、渠道的获客成本与回收效果，指导投放预算分配。


### 指标含义

- `new_user_cnt` — 广告归因带来的新增用户数
- `pay_amt` — 剔除测试用户后的有效订单与订阅充值总金额
- `ad_revenue` — 用户观看广告产生的有效变现总收益
- `dau` — 广告归因的每日活跃用户数


### 过滤条件含义

- `is_valid_report_v5 = 1 AND NOT campaign_id IS NULL AND campaign_id <> ''` → 筛选v5版有效且有广告计划的归因数据
- `d.device_code IS NULL AND d.user_id IS NULL` → 排除内部测试白名单设备和用户
- `order_status IN (2, 5)` → 筛选支付成功的有效订单
- `status IN (1, 2, 4, 5)` → 筛选处于生效状态的订阅记录
- `ecpm > 0` → 筛选产生实际收益的广告变现记录


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告归因匹配明细
- `dim.dim_user_account_view` — 提供用户国家、平台等基础属性
- `dim.dim_mg_campaign_info_view` — 提供广告计划、渠道等维度信息
- `dim.dim_white_device_view` — 用于识别并排除内部测试用户
- `dwm.dwm_trade_user_order_1d` — 提供用户单次购买充值金额
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅扣费金额
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户看广告产生的变现收益
- `dwm.dwm_user_wide_active_1d` — 提供用户活跃明细
- `dim.dim_short_play_id_info` — 提供短剧基础信息

---

文件：ads/ads_ad_perspective_v5.sql
层级：ads

## CTE 血缘

### CTE: ad_amtch

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, user_id, campaign_id, cp_channel, cp_short_play_id, cp_invest, cp_campaign_name, cp_account_id, cp_optimizer, is_valid_report_v5
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v5 = 1 /* 注意条件，v5的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> ''

### CTE: new_user

  [MAIN] `ad_amtch`  别名 `a`
    用到字段：dt, campaign_id, channel, short_play_id, invest, campaign_name, account_id, optimizer, user_id

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：platform, country_code, user_id

### CTE: pay_date

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, dt, platform, status, device_code, pay_amt, order_status, campaign_id_v5
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `e`
    用到字段：channel, short_play_id, invest, campaign_name, account_id, optimizer, campaign_id, user_id, dt, platform, status, pay_amt, order_status, campaign_id_v5
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：user_id, dt, device_code, platform, status, pay_amt, order_status, campaign_id_v5
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `ad_amtch`
    用到字段：user_id, dt

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, platform, pay_amt, order_status, campaign_id_v5
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, platform, status, pay_amt, campaign_id_v5
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 4, 5)

### CTE: ad_amt

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：country_code, user_id, dt, ad_unit_id, ecpm, platform, campaign_id_v5, reg_tm

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：dt, user_id, ad_unit_id, ecpm, country_code, platform, ad_unit, rate, campaign_id_v5, reg_tm

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `d`
    用到字段：channel, short_play_id, invest, campaign_name, account_id, optimizer, campaign_id, dt, user_id, ad_unit_id, ecpm, country_code, platform, campaign_id_v5, reg_tm

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ad_unit_id, ecpm, country_code, platform, campaign_id_v5, reg_tm
    过滤条件：WHERE dt = '${date_var}' AND ecpm > 0

  [MAIN] `ad_amtch`
    用到字段：user_id, dt

### CTE: bitmap_dau

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, platform, country_code, user_id
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `ads.ads_wide_user_create_v5_1d`  别名 `au`
    用到字段：dt, user_id, match_id, campaign_name, channel, optimizer, invest, account_id, campaign_id_v5, short_play_code
    过滤条件：WHERE dt <= '${date_var}'

  [MAIN] `dim.dim_short_play_id_info`  别名 `c`
    用到字段：short_play_id, short_play_code, dt, user_id, match_id
    过滤条件：WHERE dt <= '${date_var}'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `b`

  [LEFT] `dim.dim_short_play_id_info`  别名 `c`
    用到字段：fst_language_code, short_play_code, short_play_id, user_id, dt
    JOIN ON：b.short_play_id = c.short_play_id

  [LEFT] 内联子查询 `d`
    来源表：dim.dim_mg_optimizer_view
    过滤条件：del_flag = 0 AND NOT optimizer_short_name IS NULL AND optimizer_short_name <> ''

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | ad_amtch | dim.dim_user_account_view | dim.dim_mg_campaign_info_view | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dim.dim_admob_amt_fix_rate_info | dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_user_wide_active_1d | ads.ads_wide_user_create_v5_1d | dim.dim_short_play_id_info