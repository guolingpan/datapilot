# ads.ads_bi_phoenix_project_dau_arpu_1d

## 业务说明

**定义**：统计Phoenix项目每日活跃用户数及各变现渠道的ARPU表现。

**使用场景**：供产品和运营团队监控大盘活跃度及商业化变现效率，评估订阅、内购及广告的综合收益表现。


### 指标含义

- `dau` — 每日活跃用户总数（排除空用户ID）
- `sub_revenue` — 每日有效订阅产生的总收入
- `iap_revenue` — 每日成功的内购订单总收入
- `ad_revenue` — 每日有效广告展示产生的总收入
- `arpu` — 每日总收入除以当日活跃用户数


### 过滤条件含义

- `WHERE s.status IN (1, 2, 5)` → 筛选状态为成功或有效的订阅记录
- `WHERE o.order_status IN (2, 5)` → 筛选状态为成功的内购订单
- `WHERE r.ecpm > 0` → 筛选产生实际收益的有效广告展示


### 来源表作用

- `dwm.dwm_user_wide_active_1d` — 提供每日活跃用户基础大盘数据
- `dwm.dwm_trade_user_subscribe_1d` — 提供用户订阅行为及对应收入数据
- `dwm.dwm_trade_user_order_1d` — 提供用户内购订单及对应收入数据
- `dwm.dwm_ad_user_ad_revenue_1d` — 提供用户观看广告产生的收益数据

---

文件：ads/ads_bi_phoenix_project_dau_arpu_1d.sql
层级：ads

## CTE 血缘

### CTE: params

### CTE: active_user_day

  [MAIN] `dwm.dwm_user_wide_active_1d`  别名 `a`
    用到字段：dt, user_id
    过滤条件：WHERE NOT a.user_id IS NULL

  [MAIN] `params`  别名 `p`
    用到字段：start_dt, end_dt
    过滤条件：WHERE NOT a.user_id IS NULL

### CTE: sub_order_user_day

  [MAIN] `dwm.dwm_trade_user_subscribe_1d`  别名 `s`
    用到字段：dt, user_id, pay_amt, status
    过滤条件：WHERE s.status IN (1, 2, 5) AND NOT s.user_id IS NULL

  [MAIN] `params`  别名 `p`
    用到字段：start_dt, end_dt
    过滤条件：WHERE s.status IN (1, 2, 5) AND NOT s.user_id IS NULL

### CTE: iap_order_user_day

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `o`
    用到字段：dt, user_id, pay_amt, order_status
    过滤条件：WHERE o.order_status IN (2, 5) AND NOT o.user_id IS NULL

  [MAIN] `params`  别名 `p`
    用到字段：start_dt, end_dt
    过滤条件：WHERE o.order_status IN (2, 5) AND NOT o.user_id IS NULL

### CTE: iap_first_pay_user

  [MAIN] `dwm.dwm_trade_user_order_1d`  别名 `o`
    用到字段：user_id, dt, order_status
    过滤条件：WHERE o.order_status IN (2, 5) AND NOT o.user_id IS NULL

  [MAIN] `params`  别名 `p`
    用到字段：end_dt
    过滤条件：WHERE o.order_status IN (2, 5) AND NOT o.user_id IS NULL

### CTE: ad_user_day

  [MAIN] `dwm.dwm_ad_user_ad_revenue_1d`  别名 `r`
    用到字段：dt, user_id, ecpm
    过滤条件：WHERE NOT r.user_id IS NULL AND r.ecpm > 0

  [MAIN] `params`  别名 `p`
    用到字段：start_dt, end_dt
    过滤条件：WHERE NOT r.user_id IS NULL AND r.ecpm > 0

### CTE: sub_valid_span

  [MAIN] `dwd.dwd_trade_subscription_user_view`  别名 `s`
    用到字段：user_id, start_time, end_time
    过滤条件：WHERE NOT s.user_id IS NULL

  [MAIN] `params`  别名 `p`
    用到字段：start_dt, end_dt
    过滤条件：WHERE NOT s.user_id IS NULL

### CTE: sub_member_day

  [MAIN] `active_user_day`  别名 `a`
    用到字段：dt, user_id

  [MAIN] `sub_valid_span`  别名 `v`
    用到字段：user_id, start_dt, end_dt

### CTE: iap_paid_member_day

  [MAIN] `active_user_day`  别名 `a`
    用到字段：dt, user_id

  [MAIN] `iap_first_pay_user`  别名 `p`
    用到字段：user_id, first_iap_dt

### CTE: dau_user_flag

  [MAIN] `active_user_day`  别名 `a`
    用到字段：dt, user_id

  [MAIN] `sub_member_day`
    用到字段：dt, user_id

  [MAIN] `iap_paid_member_day`
    用到字段：dt, user_id

  [MAIN] `sub_order_user_day`
    用到字段：dt, user_id

  [MAIN] `iap_order_user_day`
    用到字段：dt, user_id

### CTE: user_cnt_day

  [MAIN] `dau_user_flag`
    用到字段：dt, has_sub_member, has_iap_paid, has_sub_order, has_iap_order, has_pay_order, has_pay_user

### CTE: sub_rev_day

  [MAIN] `sub_order_user_day`
    用到字段：dt, sub_revenue

### CTE: iap_rev_day

  [MAIN] `iap_order_user_day`
    用到字段：dt, iap_revenue

### CTE: free_rev_day

  [MAIN] `dau_user_flag`  别名 `t`
    用到字段：dt, user_id, has_pay_order, has_sub_member, has_iap_paid
    过滤条件：WHERE t.has_sub_member = 0 AND t.has_iap_paid = 0 AND t.has_pay_order = 0

  [MAIN] `ad_user_day`  别名 `a`
    用到字段：ad_revenue, dt, user_id
    过滤条件：WHERE t.has_sub_member = 0 AND t.has_iap_paid = 0 AND t.has_pay_order = 0

### CTE: all_day

  [MAIN] `free_rev_day`
    用到字段：dt

  [MAIN] `iap_rev_day`
    用到字段：dt

  [MAIN] `user_cnt_day`
    用到字段：dt

  [MAIN] `sub_rev_day`
    用到字段：dt

## 最终 SELECT 血缘

  [MAIN] `all_day`  别名 `d`
    用到字段：dt

  [LEFT] `user_cnt_day`  别名 `u`
    用到字段：dau, sub_user_cnt, iap_user_cnt, pay_user_cnt, sub_order_user_cnt, iap_order_user_cnt, pay_order_user_cnt, free_user_cnt, dt
    JOIN ON：d.dt = u.dt

  [LEFT] `sub_rev_day`  别名 `s`
    用到字段：sub_revenue, dt, user_id, pay_amt, start_time, end_time, status
    JOIN ON：d.dt = s.dt

  [LEFT] `iap_rev_day`  别名 `i`
    用到字段：iap_revenue, dt, user_id
    JOIN ON：d.dt = i.dt

  [LEFT] `free_rev_day`  别名 `f`
    用到字段：free_revenue, dt
    JOIN ON：d.dt = f.dt

**全部来源表**：dwm.dwm_user_wide_active_1d | params | dwm.dwm_trade_user_subscribe_1d | dwm.dwm_trade_user_order_1d | dwm.dwm_ad_user_ad_revenue_1d | dwd.dwd_trade_subscription_user_view | active_user_day | sub_valid_span | iap_first_pay_user | sub_member_day | iap_paid_member_day | sub_order_user_day | iap_order_user_day | dau_user_flag | ad_user_day | free_rev_day | iap_rev_day | user_cnt_day | sub_rev_day | all_day