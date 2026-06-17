# ads.ads_bi_user_dau_composition_1d

## 业务说明

**定义**：统计日活用户的商业化构成，用于分析大盘变现结构及用户价值。

**使用场景**：商业化和运营团队使用。用于监控各类变现用户规模占比，评估商业化策略效果及指导后续转化。


### 指标含义

- `dau` — 触发启动或交互事件的去重活跃用户数
- `sub_user` — 历史至今仅产生过订阅行为的活跃用户数
- `iap_user` — 历史至今仅产生过内购行为的活跃用户数
- `iap_sub_user` — 历史至今既有内购又有订阅的活跃用户数
- `pay_user` — 历史至今产生过任意付费行为的活跃用户数
- `ad_user` — 历史无付费且当日有广告展示的活跃用户数
- `inactive_user` — 历史无付费且当日无广告展示的活跃用户数


### 过滤条件含义

- `order_status IN (2, 5)` → 筛选已支付或已完成的有效内购订单
- `status IN (1, 2, 5)` → 筛选处于生效或特定有效状态的订阅记录
- `event_name IN ('app_launch', 'app_start', 'interactive')` → 筛选启动或交互等代表真实活跃的事件


### 来源表作用

- `dwm.dwm_user_wide_active_1d` — 提供当日活跃用户大盘底座及基础维度
- `dwm.dwm_trade_user_order_1d` — 提供用户历史内购付费状态判定依据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户历史订阅付费状态判定依据
- `dwm.dwm_ad_user_ad_real_impressions_1d` — 提供用户当日广告展示变现状态判定依据
- `dwm.dwm_trade_user_online_subscribe_1d` — 提供用户当日在线订阅状态判定依据

---

文件：ads/ads_bi_user_dau_composition_1d.sql
层级：ads

## CTE 血缘

### CTE: pay_data

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, dt, order_status
    过滤条件：WHERE dt <= '${date_var}' AND order_status IN (2, 5)

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`
    用到字段：user_id, dt, status
    过滤条件：WHERE dt <= '${date_var}' AND status IN (1, 2, 5)

## 最终 SELECT 血缘

  [MAIN] `dwm.dwm_user_wide_active_1d`  别名 `a`
    用到字段：dt, reg_days, country_code, app_version, app_language, user_id, event_name, platform
    过滤条件：WHERE a.dt = '${date_var}' AND a.event_name IN ('app_launch', 'app_start', 'interactive')

  [LEFT] `pay_data`  别名 `b`
    用到字段：user_id, iap_tp, sub_tp
    JOIN ON：a.user_id = b.user_id

  [LEFT] 内联子查询 `c`
    来源表：dwm.dwm_ad_user_ad_real_impressions_1d
    过滤条件：dt = '${date_var}'

  [LEFT] 内联子查询 `d`
    来源表：dwm.dwm_trade_user_online_subscribe_1d
    过滤条件：dt = '${date_var}'

**分组维度**：1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 /* ) v where platform is null */

**输出指标（聚合）**：
  - `dau` = `BITMAP_AGG(a.user_id) AS dau`
  - `sub_user` = `BITMAP_AGG(CASE WHEN b.iap_tp = 0 AND b.sub_tp = 1 THEN b.user_id ELSE NULL END) AS sub_user /* 历史仅订阅的用户 */`
  - `iap_user` = `BITMAP_AGG(CASE WHEN b.iap_tp = 1 AND b.sub_tp = 0 THEN b.user_id ELSE NULL END) AS iap_user /*   历史仅内购的用户 */`
  - `iap_sub_user` = `BITMAP_AGG(CASE WHEN b.iap_tp = 1 AND b.sub_tp = 1 THEN b.user_id ELSE NULL END) AS iap_sub_user /* 历史有内购且订阅的用户 */`
  - `pay_user` = `BITMAP_AGG(b.user_id) AS pay_user /*  历史有付费用户 */`
  - `ad_user` = `BITMAP_AGG(CASE WHEN b.user_id IS NULL AND NOT c.user_id IS NULL THEN c.user_id ELSE NULL END) AS ad_user /* 历史无付费且当日有广告行为用户 */`
  - `inactive_user` = `BITMAP_AGG(CASE WHEN b.user_id IS NULL AND c.user_id IS NULL THEN a.user_id ELSE NULL END) AS inactive_user /* 历史无付费且当日无广告行为用户 */`

**全部来源表**：dwm.dwm_trade_user_order_1d | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_user_wide_active_1d | pay_data