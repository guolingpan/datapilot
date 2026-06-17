# ads.ads_bs_natural_user_short_play_stats_v2_bak

## 业务说明

**定义**：统计每日自然用户在短剧业务中的广告变现、订阅及订单收入情况。

**使用场景**：供运营和管理层评估自然流量的商业化变现能力，指导自然量增长策略及ROI分析。


### 过滤条件含义

- `WHERE c.campaign_id IS NULL AND (d.device_code IS NULL OR d.user_id IS NULL)` → 筛选无广告归因的自然用户并排除测试设备
- `WHERE TO_DATE(CAST(create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND status IN (4, 5) AND is_test = 2` → 筛选当日状态正常且非测试的有效订阅记录
- `WHERE TO_DATE(CAST(pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND o` → 筛选当日支付成功的非测试有效订单


### 来源表作用

- `ods.ods_bs_ad_match` — 识别用户是否为自然量（无广告归因）
- `ods.ods_bs_white_device` — 提供测试设备白名单用于剔除测试数据
- `ods.ods_bs_user` — 提供用户基础信息及注册时间
- `dwd.dwd_app_event_all_ad_impressions_1d` — 提供用户每日广告曝光明细
- `dwd.dwd_ad_income_rate_1d` — 提供广告单元收益率用于计算广告收入
- `ods.ods_bs_subscription_user` — 提供用户订阅行为及实际收入数据
- `ods.ods_bs_order` — 提供用户单片购买或充值订单收入数据

---

文件：ads/ads_bs_natural_user_short_play_stats_v2_bak.sql
层级：ads

## CTE 血缘

### CTE: tmp_natrual_user_short_play_v2

  [MAIN] `ods.ods_bs_ad_match`  别名 `c`
    用到字段：user_id, is_stat_report, campaign_id, real_dollar, dollar, is_test, event_extra, create_time, status, order_status, pay_time
    过滤条件：WHERE c.campaign_id IS NULL AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_white_device`  别名 `d`
    用到字段：device_code, user_id, real_dollar, dollar, is_test, event_extra, create_time, status, order_status, pay_time
    过滤条件：WHERE c.campaign_id IS NULL AND (d.device_code IS NULL OR d.user_id IS NULL)

  [MAIN] `ods.ods_bs_user`
    用到字段：create_time

  [MAIN] `dwd.dwd_app_event_all_ad_impressions_1d`  别名 `a`
    用到字段：user_id, event_extra, dt, country_code
    过滤条件：WHERE a.dt = TO_DATE('${date_var}')

  [MAIN] `dwd.dwd_ad_income_rate_1d`  别名 `b`
    用到字段：rate, ad_unit, dt, event_extra, country_code
    过滤条件：WHERE a.dt = TO_DATE('${date_var}')

  [MAIN] `ods.ods_bs_subscription_user`
    用到字段：user_id, real_dollar, is_test, status, create_time
    过滤条件：WHERE TO_DATE(CAST(create_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND status IN (4, 5) AND is_test = 2

  [MAIN] `ods.ods_bs_order`
    用到字段：user_id, dollar, is_test, order_status, pay_time
    过滤条件：WHERE TO_DATE(CAST(pay_time AS TIMESTAMPNTZ) AT TIME ZONE '+00:00' AT TIME ZONE '+08:00') = TO_DATE('${date_var}') AND order_status IN (2, 5) AND is_test = 2

## 最终 SELECT 血缘

  [MAIN] 内联子查询 `a`
    来源表：dws.dws_user_behavior_1d
    过滤条件：dt = '${date_var}'

  [LEFT] `tmp_natrual_user_short_play_v2`  别名 `b`
    用到字段：all_ad_income, new_ad_income, new_user_pay_count, pay_user_count, all_order, all_subscription, new_user_order, new_user_subscription, order_user_count, subscription_user_count, new_user_order_count, new_user_subscription_count, all_ad_income_fix, new_ad_income_fix, refund_user_count, new_user_refund_count, country_code, short_play_id, user_id, device_code, is_new_user, rate, ad_unit, dt
    JOIN ON：a.country_code = b.country_code AND a.short_play_id = b.short_play_id

**全部来源表**：ods.ods_bs_ad_match | ods.ods_bs_white_device | ods.ods_bs_user | dwd.dwd_app_event_all_ad_impressions_1d | dwd.dwd_ad_income_rate_1d | ods.ods_bs_subscription_user | ods.ods_bs_order | tmp_natrual_user_short_play_v2