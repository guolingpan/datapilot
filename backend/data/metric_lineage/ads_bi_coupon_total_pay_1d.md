# ads.ads_bi_coupon_total_pay_1d

## 业务说明

**定义**：统计特定活动下优惠券的曝光、使用及最终支付转化情况。

**使用场景**：运营和市场团队用于评估活动优惠券的拉收效果及转化漏斗，优化发券策略。


### 指标含义

- `total_pay_amount` — 使用活动优惠券带来的总支付金额
- `total_pay_user_cnt` — 使用活动优惠券成功支付的去重用户数


### 过滤条件含义

- `h5_address LIKE 'https://activity.flareflow.tv/index.html#/h5Link/FULL%' AND event_name IN ('bf_act_entry_show_all', 'bf_act_entry_click_all')` → 筛选黑五活动页面的曝光与点击事件
- `a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> ''` → 筛选带有活动链接的真实播放行为
- `GET_JSON_OBJECT(item, '$.type') = 4` → 筛选配置类型为优惠券的链接
- `a.order_status IN ('2', '5')` → 筛选支付成功或已完成的有效订单


### 来源表作用

- `dwm.dwm_market_user_bf_act_entry_show_click_all_1d` — 提供活动入口曝光与点击数据
- `dwd.dwd_flow_app_event_all_view` — 提供用户短剧播放行为明细
- `dwm.dwm_trade_wide_order_create_info_1d` — 提供活动相关的订单创建明细
- `dim.dim_mg_link_generation_view` — 提供活动链接与优惠券的映射关系
- `dim.dim_mg_coupon_view` — 提供优惠券基础属性信息
- `dwd.dwd_trade_bs_order_view` — 提供订单支付状态与金额数据
- `dim.dim_short_play_id_info` — 提供短剧基础属性信息
- `dim.dim_user_account_view` — 提供用户账户基础信息

---

文件：ads/ads_bi_coupon_total_pay_1d.sql
层级：ads

## CTE 血缘

### CTE: bf_act_show

  [MAIN] `dwm.dwm_market_user_bf_act_entry_show_click_all_1d`
    用到字段：dt, country_code, app_language, platform, h5_address, reg_days, user_id, show_click_cnt, event_name
    过滤条件：WHERE h5_address LIKE 'https://activity.flareflow.tv/index.html#/h5Link/FULL%' AND event_name IN ('bf_act_entry_show_all', 'bf_act_entry_click_all') AND dt = '${date_var}'

### CTE: reel_play

  [MAIN] `dwd.dwd_flow_app_event_all_view`  别名 `a`
    用到字段：dt, country_code, app_language, platform, user_id, event_extra, event_name
    过滤条件：WHERE a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> '' AND a.dt = '${date_var}'

  [MAIN] `dim.dim_mg_link_generation_view`  别名 `b`
    用到字段：id, link_address, event_extra
    过滤条件：WHERE a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> '' AND a.dt = '${date_var}'

  [MAIN] `dim.dim_short_play_id_info`  别名 `c`
    用到字段：short_play_code, event_extra, total_episodes
    过滤条件：WHERE a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> '' AND a.dt = '${date_var}'

  [MAIN] `dim.dim_user_account_view`  别名 `d`
    用到字段：user_id, dt, event_extra
    过滤条件：WHERE a.event_name = 'play_time_real' AND COALESCE(b.link_address, '') <> '' AND a.dt = '${date_var}'

### CTE: order_create

  [MAIN] `dwm.dwm_trade_wide_order_create_info_1d`  别名 `a`
    用到字段：dt, country_code, app_language, platform, h5_address, user_id, order_create_cnt, reg_days
    过滤条件：WHERE a.dt = '${date_var}' AND COALESCE(h5_address, '') LIKE 'https://activity.flareflow.tv/index.html#/h5Link/FULL%'

### CTE: link_coupon_name

  [MAIN] `dim.dim_mg_link_generation_view`
    用到字段：link_address, link_title, item, content
    过滤条件：WHERE GET_JSON_OBJECT(item, '$.type') = 4

### CTE: coupon_name_id

  [MAIN] `dim.dim_mg_coupon_view`
    用到字段：id, coupon_name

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

  [MAIN] `bf_act_show`  别名 `a`
    用到字段：country_code, app_language, platform, user_type, h5_address, show_uv, click_uv, show_pv, click_pv, dt

  [MAIN] `reel_play`  别名 `b`
    用到字段：country_code, app_language, platform, user_type, h5_address, play_uv, eff_play_uv, play_time, play_reel, episode_cnt, finish_uv, dt

  [MAIN] `order_create`  别名 `c`
    用到字段：country_code, app_language, platform, user_type, h5_address, order_uv, order_cnt, dt

  [MAIN] `pay_success`  别名 `d`
    用到字段：country_code, app_language, platform, user_type, h5_address, pay_uv, pay_cnt, amount, dt

  [MAIN] `dim.dim_mg_link_generation_view`  别名 `g`
    用到字段：id, link_title, link_address

## 最终 SELECT 血缘

  [MAIN] `temp`

**全部来源表**：dwm.dwm_market_user_bf_act_entry_show_click_all_1d | dwd.dwd_flow_app_event_all_view | dim.dim_mg_link_generation_view | dim.dim_short_play_id_info | dim.dim_user_account_view | dwm.dwm_trade_wide_order_create_info_1d | dim.dim_mg_coupon_view | dwd.dwd_trade_bs_order_view | coupon_id_pay | coupon_name_id | link_coupon_name | bf_act_show | reel_play | order_create | pay_success | temp