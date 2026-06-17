# ads.ads_bs_natural_user_short_play_stats_v2

## 业务说明

**定义**：统计自然用户在短剧业务中的充值、订阅及广告变现情况。

**使用场景**：供运营和管理层评估自然流量的用户价值与变现能力，优化运营策略。


### 指标含义

- `pay_amt` — 用户单日充值与订阅支付的有效总金额
- `ecpm` — 用户单日观看广告贡献的千次展示预期收入


### 过滤条件含义

- `c.campaign_id IS NULL AND (d.device_code IS NULL OR d.user_id IS NULL)` → 筛选自然流量用户并排除黑名单设备
- `order_status IN (2, 5)` → 筛选已支付或成功的有效订单
- `status IN (1, 2, 4, 5)` → 筛选处于生效或成功状态的订阅记录


### 来源表作用

- `dwd.dwd_ad_bs_ad_match_view` — 识别用户来源，筛选自然流量
- `dim.dim_white_device_view` — 用于排除黑名单或异常设备
- `dim.dim_user_account_view` — 提供用户基础账户维度信息
- `dim.dim_admob_amt_fix_rate_info` — 提供广告收入的汇率修正比例
- `dwm.dwm_trade_user_order_1d` — 提供用户单点充值订单金额数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅内购金额数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户观看广告产生的收益数据
- `dim.dim_user_account` — 作为主表提供全局用户基础维度

---

文件：ads/ads_bs_natural_user_short_play_stats_v2.sql
层级：ads

## CTE 血缘

### CTE: tmp_natrual_user_short_play_v2

  [MAIN] `dwd.dwd_ad_bs_ad_match_view`  别名 `c`
    用到字段：user_id, country_code, short_play_id, device_code, is_stat_report, campaign_id, pay_amt, dt, reg_country_code, ad_unit_id, order_status, status, ecpm
    过滤条件：/*   过滤掉广告归因的来的用户和 不是黑名单的用户 */ WHERE c.campaign_id IS NULL AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_white_device_view`  别名 `d`
    用到字段：user_id, country_code, short_play_id, device_code, pay_amt, dt, reg_country_code, ad_unit_id, order_status, status, ecpm
    过滤条件：/*   过滤掉广告归因的来的用户和 不是黑名单的用户 */ WHERE c.campaign_id IS NULL AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `dim.dim_user_account_view`
    用到字段：user_id, country_code, short_play_id, device_code, dt

  [MAIN] `dim.dim_admob_amt_fix_rate_info`  别名 `fix`
    用到字段：rate, dt, user_id, reg_country_code, ad_unit_id, country_code, ad_unit, ecpm

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, pay_amt, dt, order_status
    过滤条件：WHERE dt = '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, pay_amt, dt, status
    过滤条件：WHERE dt = '${date_var}' AND status IN (1, 2, 4, 5)

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`
    用到字段：dt, user_id, reg_country_code, ad_unit_id, ecpm
    过滤条件：WHERE dt = '${date_var}'

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dim.dim_user_account_view
    过滤条件：c.campaign_id IS NULL

  [INNER] `tmp_natrual_user_short_play_v2`  别名 `b`
    用到字段：dt, all_ad_income, new_ad_income, new_user_pay_count, pay_user_count, all_order, all_subscription, new_user_order, new_user_subscription, order_user_count, subscription_user_count, new_user_order_count, new_user_subscription_count, all_ad_income_fix, new_ad_income_fix, refund_user_count, new_user_refund_count, country_code, short_play_id, user_id, device_code, is_new_user
    JOIN ON：a.country_code = b.country_code AND a.short_play_id = b.short_play_id

**全部来源表**：dwd.dwd_ad_bs_ad_match_view | dim.dim_white_device_view | dim.dim_user_account_view | dim.dim_admob_amt_fix_rate_info | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_ad_user_ad_revenue_1d | tmp_natrual_user_short_play_v2