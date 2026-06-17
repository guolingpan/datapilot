# ads.ads_bi_active_user_sku_data_1d

## 业务说明

**定义**：统计日活用户的付费与广告变现情况，用于商品维度的商业化分析。

**使用场景**：商业化和运营团队使用，分析不同商品下活跃用户的付费与广告变现构成及当日营收转化，指导变现策略。


### 指标含义

- `dau` — 当日触发启动或交互事件的活跃用户数
- `sub_user` — 历史至今有过订阅行为的活跃用户数
- `iap_user` — 历史至今有过内购行为的活跃用户数
- `iap_sub_user` — 历史至今既有内购又有订阅的活跃用户数
- `pay_user` — 历史至今有过任何付费行为的活跃用户数
- `ad_user` — 历史无付费且当日有广告曝光的活跃用户数
- `inactive_user` — 历史无付费且当日无广告曝光的活跃用户数
- `pay_unt` — 当日发生付费行为的活跃用户数
- `pay_amt` — 当日产生的总付费金额
- `pay_cnt` — 当日产生的总付费次数


### 过滤条件含义

- `event_name IN ('app_launch', 'app_start', 'interactive')` → 筛选真正的App启动或交互活跃用户
- `order_status IN (2, 5)` → 筛选支付成功或已完成的有效内购订单
- `status IN (1, 2, 5)` → 筛选生效中或已完成的有效订阅记录


### 来源表作用

- `dwm.dwm_user_wide_active_1d` — 提供当日活跃用户基础底表
- `dwm.dwm_trade_user_order_1d` — 提供用户历史及当日内购订单数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户历史及当日订阅记录数据
- `dwm.dwm_ad_user_ad_real_impressions_1d` — 识别当日产生广告曝光的用户
- `dwm.dwm_trade_user_online_subscribe_1d` — 提供当日在线订阅明细数据

---

文件：ads/ads_bi_active_user_sku_data_1d.sql
层级：ads

## CTE 血缘

### CTE: act_user

  [MAIN] `dwm.dwm_user_wide_active_1d`  别名 `a`
    用到字段：dt, platform, country_code, app_version, app_language, user_id, reg_days, event_name, reg_tm, lst_tm
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('app_launch', 'app_start', 'interactive')

### CTE: pay_data

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, dt, order_status
    过滤条件：WHERE dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, dt, status
    过滤条件：WHERE dt <= '${date_var}' AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] `act_user`  别名 `a`
    用到字段：dt, country_code, app_version, app_language, user_id, platform, reg_days, sku_id, product_id, pay_amt, order_status, status, event_name, reg_tm, lst_tm

  [LEFT] `pay_data`  别名 `b`
    用到字段：user_id, tp, gp_sku_id, sku_id, product_id
    JOIN ON：a.user_id = b.user_id

  [LEFT] 内联子查询 `pay`
    来源表：pay_data

  [LEFT] 内联子查询 `c`
    来源表：dwm.dwm_ad_user_ad_real_impressions_1d
    过滤条件：dt = '${date_var}'

  [LEFT] 内联子查询 `d`
    来源表：dwm.dwm_trade_user_online_subscribe_1d
    过滤条件：dt = '${date_var}'

  [LEFT] 内联子查询 `e`
    来源表：dwm.dwm_trade_user_order_1d, dwm.dwm_trade_user_sub
    过滤条件：a.dt = '${date_var}' AND a.

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10

**输出指标（聚合）**：
  - `dau` = `BITMAP_AGG(a.user_id) AS dau`
  - `sub_user` = `BITMAP_AGG(CASE WHEN b.tp = 2 THEN b.user_id ELSE NULL END) AS sub_user /*  历史有订阅用户 */`
  - `iap_user` = `BITMAP_AGG(CASE WHEN b.tp = 1 THEN b.user_id ELSE NULL END) AS iap_user /*  历史有内购用户 */`
  - `iap_sub_user` = `BITMAP_AGG(CASE WHEN NOT pay.user_id IS NULL THEN pay.user_id ELSE NULL END) AS iap_sub_user /* 历史有内购且订阅的用户 */`
  - `pay_user` = `BITMAP_AGG(b.user_id) AS pay_user /*  历史有付费用户 */`
  - `ad_user` = `BITMAP_AGG(CASE WHEN b.user_id IS NULL AND NOT c.user_id IS NULL THEN c.user_id ELSE NULL END) AS ad_user /* 历史无付费且当日有广告行为用户 */`
  - `inactive_user` = `BITMAP_AGG(CASE WHEN b.user_id IS NULL AND c.user_id IS NULL THEN a.user_id ELSE NULL END) AS inactive_user /* 历史无付费且当日无广告行为用户 */`
  - `pay_unt` = `BITMAP_AGG(e.user_id) AS pay_unt`
  - `pay_amt` = `SUM(e.pay_amt) AS pay_amt`
  - `pay_cnt` = `SUM(e.pay_cnt) AS pay_cnt`

**全部来源表**：dwm.dwm_user_wide_active_1d | dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | act_user | pay_data