# ads.ads_bi_coupon_jujuan_pay_1d

## 业务说明

**定义**：统计剧卷优惠券活动的播放、下单及支付转化情况的日级报表。

**使用场景**：运营人员使用，用于评估剧卷和优惠券活动的拉新与付费转化效果，辅助优化营销策略。


### 指标含义

- `order_create_cnt` — 活动引导的订单创建总数
- `pay_success_cnt` — 活动引导的支付成功订单总数


### 过滤条件含义

- `a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> ''` → 筛选由活动链接引导的真实播放行为
- `COALESCE(h5_address, '') LIKE 'https://activity.flareflow.tv/index.html#/h5Link/FULL%'` → 筛选特定H5剧卷活动的订单
- `GET_JSON_OBJECT(item, '$.type') = 4` → 筛选类型为剧卷或优惠券的活动链接
- `a.order_status IN ('2', '5')` → 筛选状态为支付成功的订单


### 来源表作用

- `dwd.dwd_flow_app_event_all_view` — 提供用户短剧播放行为明细
- `dim.dim_mg_link_generation_view` — 提供活动链接与优惠券配置信息
- `dim.dim_user_account_view` — 提供用户账户基础信息
- `dim.dim_short_play_id_info` — 提供短剧基础属性信息
- `dwm.dwm_trade_wide_order_create_info_1d` — 提供活动相关的订单创建汇总数据
- `dim.dim_mg_coupon_view` — 提供优惠券基础属性信息
- `dwd.dwd_trade_bs_order_view` — 提供订单的最终支付状态明细

---

文件：ads/ads_bi_coupon_jujuan_pay_1d.sql
层级：ads

## CTE 血缘

### CTE: reel_play

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, country_code, app_language, platform, event_extra, user_id, event_name
    过滤条件：WHERE a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> '' AND a.dt = '${date_var}'

  [MAIN] `dim.dim_mg_link_generation_view`  别名 `b`
    用到字段：id, link_address, event_extra
    过滤条件：WHERE a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> '' AND a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `c`
    用到字段：event_extra, user_id, dt
    过滤条件：WHERE a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> '' AND a.dt = '${date_var}'

  [MAIN] `dim.dim_short_play_id_info`  别名 `d`
    用到字段：event_extra, short_play_code, total_episodes
    过滤条件：WHERE a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> '' AND a.dt = '${date_var}'

### CTE: order_create

  [MAIN] `dwm.dwm_trade_wide_order_create_info_1d`  别名 `a`
    用到字段：dt, country_code, app_language, platform, h5_address, coupon_id, user_id, order_create_cnt, reg_days
    过滤条件：WHERE a.dt = '${date_var}' AND COALESCE(h5_address, '') LIKE 'https://activity.flareflow.tv/index.html#/h5Link/FULL%'

### CTE: link_coupon_name

  [MAIN] `dim.dim_mg_link_generation_view`
    用到字段：link_address, link_title, item, content
    过滤条件：WHERE GET_JSON_OBJECT(item, '$.type') = 4

### CTE: coupon_name_id

  [MAIN] `dim.dim_mg_coupon_view`
    用到字段：id, coupon_name, coupon_type

### CTE: coupon_id_pay

  [MAIN] `dwd.dwd_trade_bs_order_view`  别名 `a`
    用到字段：dt, user_id, country_code, app_language, platform, coupon_id, dollar, order_status, pay_time
    过滤条件：WHERE a.order_status IN ('2', '5') AND CAST(a.pay_time AS DATE) >= '${date_var}' AND CAST(a.pay_time AS DATE) <= '${date_var}' AND a.coupon_id > 0

  [MAIN] `dim.dim_user_account_view`  别名 `b`
    用到字段：user_id, dt
    过滤条件：WHERE a.order_status IN ('2', '5') AND CAST(a.pay_time AS DATE) >= '${date_var}' AND CAST(a.pay_time AS DATE) <= '${date_var}' AND a.coupon_id > 0

### CTE: pay_success

  [MAIN] `coupon_id_pay`  别名 `p`
    用到字段：dt, coupon_id, country_code, app_language, platform, user_type, user_id, amount

  [MAIN] `coupon_name_id`  别名 `b`
    用到字段：id, coupon_name

  [MAIN] `link_coupon_name`  别名 `c`
    用到字段：link_address, coupon_name

### CTE: temp

  [MAIN] `reel_play`  别名 `a`
    用到字段：h5_address, country_code, app_language, platform, coupon_id, user_type, play_uv, eff_play_uv, play_reel, finish_uv, play_time, episode_cnt, dt

  [MAIN] `order_create`  别名 `c`
    用到字段：h5_address, country_code, app_language, platform, coupon_id, user_type, order_uv, order_cnt, dt

  [MAIN] `pay_success`  别名 `d`
    用到字段：h5_address, country_code, app_language, platform, coupon_id, user_type, pay_uv, pay_cnt, amount, dt

  [MAIN] `dim.dim_mg_link_generation_view`  别名 `g`
    用到字段：id, link_title, link_address

  [MAIN] `coupon_name_id`  别名 `h`
    用到字段：coupon_name, coupon_type, id

## 最终 SELECT 血缘

  [MAIN] `temp`

**全部来源表**：dwd.dwd_flow_app_event_all_view | dim.dim_mg_link_generation_view | dim.dim_user_account_view | dim.dim_short_play_id_info | dwm.dwm_trade_wide_order_create_info_1d | dim.dim_mg_coupon_view | dwd.dwd_trade_bs_order_view | coupon_id_pay | coupon_name_id | link_coupon_name | reel_play | order_create | pay_success | temp