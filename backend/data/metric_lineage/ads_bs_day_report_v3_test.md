# ads.ads_bs_day_report_v3_test

## 业务说明

**定义**：统计每日短剧投放ROI、新增、充值及广告变现的综合日报表

**使用场景**：供投放和运营团队评估各短剧及计划的买量成本与回收ROI，指导投放策略


### 指标含义

- `pay_amt` — 用户充值总金额（仅统计成功订单）
- `pay_cnt` — 用户充值总次数（仅统计成功订单）
- `invest` — 广告计划的投放消耗总金额


### 过滤条件含义

- `is_valid_report_v3 = 1 AND NOT campaign_id IS NULL AND campaign_id <> ''` → 筛选v3版有效且有关联计划的归因数据
- `d.device_code IS NULL AND d.user_id IS NULL` → 排除内部测试白名单设备和用户
- `order_status IN (2, 5)` → 筛选支付成功的充值订单
- `status IN (1, 2, 4, 5)` → 筛选生效中的有效订阅记录
- `ecpm > 0` → 筛选产生实际收益的广告变现记录


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 提供广告点击与用户的归因关联关系
- `dim.dim_user_account_view` — 提供用户基础属性及国家平台信息
- `dim.dim_mg_campaign_info_view` — 提供广告计划及投放消耗维度信息
- `dim.dim_white_device_view` — 用于识别并剔除内部测试白名单数据
- `dwm.dwm_trade_user_order_1d` — 提供用户单日充值订单明细用于算收
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户单日订阅明细用于算收
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户看广告产生的变现收益数据
- `dwm.dwm_user_wide_active_1d` — 提供单日活跃用户明细用于计算DAU
- `ads.ads_wide_user_create_v3_1d` — 提供历史新增用户用于留存活跃分析
- `dim.dim_short_play_id_info` — 提供短剧基础信息维度

---

文件：ads/ads_bs_day_report_v3_test.sql
层级：ads

## CTE 血缘

### CTE: ad_amtch

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`
    用到字段：dt, user_id, campaign_id, cp_channel, cp_short_play_id, cp_invest, cp_campaign_name, cp_account_id, cp_optimizer, is_valid_report_v3
    过滤条件：WHERE dt = '${date_var}' AND is_valid_report_v3 = 1 /* 注意条件，v3的规则 */ AND NOT campaign_id IS NULL AND campaign_id <> ''

### CTE: new_user

  [MAIN] `ad_amtch`  别名 `a`
    用到字段：dt, campaign_id, channel, short_play_id, invest, campaign_name, account_id, optimizer, user_id

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：platform, country_code, user_id

### CTE: pay_date

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：country_code, user_id, dt, pay_cnt, platform, status, device_code, pay_amt, order_status, campaign_id
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `e`
    用到字段：channel, short_play_id, invest, campaign_name, account_id, optimizer, campaign_id, user_id, dt, pay_cnt, platform, status, pay_amt, order_status
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：user_id, dt, device_code, pay_cnt, platform, status, pay_amt, order_status, campaign_id
    过滤条件：WHERE d.device_code IS NULL AND d.user_id IS NULL

  [MAIN] `ad_amtch`
    用到字段：user_id, dt

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, user_id, pay_cnt, platform, pay_amt, order_status, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：dt, user_id, pay_cnt, platform, status, pay_amt, campaign_id
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 4, 5)

### CTE: ad_amt

  [MAIN] `dim.dim_user_account_view`  别名 `acc`
    用到字段：country_code, user_id, dt, ad_unit_id, ecpm, campaign_id, platform, reg_tm

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, ad_unit, rate, reg_tm

  [MAIN] `dim.dim_mg_campaign_info_view`  别名 `d`
    用到字段：channel, short_play_id, invest, campaign_name, account_id, optimizer, campaign_id, dt, user_id, ad_unit_id, ecpm, country_code, platform, reg_tm

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, ad_unit_id, ecpm, campaign_id, country_code, platform, reg_tm
    过滤条件：WHERE dt = '${date_var}' AND ecpm > 0

  [MAIN] `ad_amtch`
    用到字段：user_id, dt

### CTE: bitmap_dau

  [MAIN] `dwm.dwm_user_wide_active_1d`
    用到字段：dt, platform, country_code, user_id
    过滤条件：WHERE dt = '${date_var}'

  [MAIN] `ads.ads_wide_user_create_v3_1d`  别名 `au`
    用到字段：dt, user_id, match_id, campaign_id, campaign_name, channel, optimizer, invest, account_id, short_play_code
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

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | ad_amtch | dim.dim_user_account_view | dim.dim_mg_campaign_info_view | dim.dim_white_device_view | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dim.dim_admob_amt_fix_rate_info | dwm.dwm_ad_user_ad_revenue_1d | dwm.dwm_user_wide_active_1d | ads.ads_wide_user_create_v3_1d | dim.dim_short_play_id_info