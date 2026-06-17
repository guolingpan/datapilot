# dwm.dwm_order_fix_decision_1d

## 业务说明

**定义**：统计每日订单收入与付费人数的修正决策数据，用于校准业务报表。

**使用场景**：数据分析师和财务人员使用，用于调整和修正每日新用户内购收入及付费人数，确保最终报表数据准确。


### 指标含义

- `new_user_income_fix` — 新用户内购收入的修正目标值
- `new_ad_income_fix` — 新用户广告收入的修正目标值
- `iap_income_mult` — 内购收入的调整乘数或系数
- `new_pay_cnt_mult` — 新增付费人数的调整乘数或系数


### 过滤条件含义

- `NOT COALESCE(user_id, match_id) IS NULL AND TRIM(CAST(COALESCE(user_id, match_id) AS TEXT)) <> ''` → 排除用户ID为空的无效注册记录
- `order_status IN (2, 5) AND pay_amt > 0` → 筛选支付成功且金额大于0的有效订单
- `order_status IN (2, 5) AND (order_type IS NULL OR order_type = 1) AND pay_amt > 0` → 筛选支付成功的有效内购订单
- `WHERE pu.user_id IS NULL` → 筛选出注册后未发生付费的新用户


### 来源表作用

- `ads.ads_bs_day_report_v3` — 提供每日基础收入与付费报表数据
- `ads.ads_wide_user_create_v3_1d` — 提供每日新注册用户明细
- `dwm.dwm_trade_user_order_1d` — 提供用户订单明细用于判断付费状态

---

文件：dwm/dwm_order_fix_decision_1d.sql
层级：dwm

## CTE 血缘

### CTE: params

### CTE: day_report

  [MAIN] `ads.ads_bs_day_report_v3`  别名 `r`
    用到字段：dt, new_user_income_fix, new_ad_income_fix, new_user_subscription, new_user_pay_count
    过滤条件：WHERE r.dt = '${date_var}'

### CTE: day_target

  [MAIN] `params`  别名 `p`
    用到字段：dt, iap_income_mult, new_pay_cnt_mult

  [MAIN] `day_report`  别名 `dr`
    用到字段：dt, new_user_subscription, new_user_income_fix, new_ad_income_fix, new_user_pay_count

### CTE: new_reg

  [MAIN] `ads.ads_wide_user_create_v3_1d`
    用到字段：dt, user_id, match_id
    过滤条件：WHERE dt = '${date_var}' AND NOT COALESCE(user_id, match_id) IS NULL AND TRIM(CAST(COALESCE(user_id, match_id) AS TEXT)) <> ''

### CTE: paid_users_any

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：user_id, pay_amt, order_status, dt, md5_key
    过滤条件：WHERE dt = '${date_var}' AND NOT md5_key IS NULL AND order_status IN (2, 5) AND pay_amt > 0

### CTE: orders_iap_paid

  [MAIN] `dwm.dwm_trade_user_order_1d`
    用到字段：dt, md5_key, pay_amt, user_id, order_status, order_type
    过滤条件：WHERE dt = '${date_var}' AND NOT md5_key IS NULL AND order_status IN (2, 5) AND (order_type IS NULL OR order_type = 1) AND pay_amt > 0

### CTE: new_users_nonpayer

  [MAIN] `new_reg`  别名 `nr`
    用到字段：dt, new_user_id
    过滤条件：WHERE pu.user_id IS NULL

  [MAIN] `paid_users_any`  别名 `pu`
    用到字段：user_id
    过滤条件：WHERE pu.user_id IS NULL

### CTE: old_iap_orders

  [MAIN] `orders_iap_paid`  别名 `o`
    用到字段：dt, md5_key, pay_amt, user_id
    过滤条件：WHERE nr.new_user_id IS NULL

  [MAIN] `new_reg`  别名 `nr`
    用到字段：new_user_id, dt
    过滤条件：WHERE nr.new_user_id IS NULL

### CTE: old_user_agg

  [MAIN] `old_iap_orders`
    用到字段：dt, raw_user_id, pay_amt
    过滤条件：WHERE NOT raw_user_id IS NULL AND TRIM(CAST(raw_user_id AS TEXT)) <> ''

### CTE: avail

  [MAIN] `day_target`  别名 `t`
    用到字段：dt, target_add_payers, target_add_iap_amt

  [MAIN] `new_users_nonpayer`

  [MAIN] `old_user_agg`

### CTE: final_target

  [MAIN] `avail`
    用到字段：dt, target_add_iap_amt, target_add_payers, cnt_new_nonpayer, cnt_old_users

### CTE: picked_new_users

  [MAIN] `new_users_nonpayer`  别名 `n`
    用到字段：dt, new_user_id

  [MAIN] `params`  别名 `p`
    用到字段：dt, pick_seed

### CTE: phase1_new_users

  [MAIN] `picked_new_users`  别名 `p`
    用到字段：dt, new_user_id, rn
    过滤条件：WHERE p.rn <= ft.final_add_payers

  [MAIN] `final_target`  别名 `ft`
    用到字段：dt, final_add_payers
    过滤条件：WHERE p.rn <= ft.final_add_payers

### CTE: picked_old_users

  [MAIN] `old_user_agg`  别名 `a`
    用到字段：dt, raw_user_id, total_pay_amt, order_cnt

### CTE: phase1_old_users

  [MAIN] `picked_old_users`  别名 `p`
    用到字段：dt, raw_user_id, rn
    过滤条件：WHERE p.rn <= ft.final_add_payers

  [MAIN] `final_target`  别名 `ft`
    用到字段：dt, final_add_payers
    过滤条件：WHERE p.rn <= ft.final_add_payers

### CTE: phase1_user_map

  [MAIN] `phase1_old_users`  别名 `o`
    用到字段：dt, raw_user_id, rn

  [MAIN] `phase1_new_users`  别名 `n`
    用到字段：new_user_id, dt, rn

### CTE: phase1_decision

  [MAIN] `old_iap_orders`  别名 `o`
    用到字段：dt, md5_key, raw_user_id, pay_amt

  [MAIN] `phase1_user_map`  别名 `m`
    用到字段：fixed_user_id, dt, raw_user_id

### CTE: phase1_amt

  [MAIN] `phase1_decision`
    用到字段：dt, pay_amt

### CTE: remaining_need

  [MAIN] `day_target`  别名 `t`
    用到字段：dt, target_add_iap_amt

  [MAIN] `phase1_amt`  别名 `a`
    用到字段：phase1_add_amt, dt

### CTE: phase2_old_user_pool

  [MAIN] `old_user_agg`  别名 `a`
    用到字段：dt, raw_user_id, total_pay_amt, order_cnt
    过滤条件：WHERE p1.raw_user_id IS NULL

  [MAIN] `phase1_old_users`  别名 `p1`
    用到字段：raw_user_id, dt
    过滤条件：WHERE p1.raw_user_id IS NULL

### CTE: phase2_old_users_selected

  [MAIN] `remaining_need`  别名 `r`
    用到字段：dt, remaining_add_amt
    过滤条件：WHERE r.remaining_add_amt > 0 AND (x.running_amt <= r.remaining_add_amt OR (x.running_amt > r.remaining_add_amt AND (x.running_amt - x.total_pay_amt) < r.remaining_add_amt))

  [MAIN] `phase2_old_user_pool`  别名 `p`
    用到字段：*, dt, total_pay_amt, raw_user_id

### CTE: phase2_need_cnt

  [MAIN] `phase2_old_users_selected`
    用到字段：dt

### CTE: phase2_new_user_pool

  [MAIN] `new_users_nonpayer`  别名 `p`
    用到字段：dt, new_user_id
    过滤条件：WHERE p1.new_user_id IS NULL

  [MAIN] `params`  别名 `pms`
    用到字段：dt, pick_seed
    过滤条件：WHERE p1.new_user_id IS NULL

  [MAIN] `phase1_new_users`  别名 `p1`
    用到字段：new_user_id, dt
    过滤条件：WHERE p1.new_user_id IS NULL

### CTE: phase2_new_users_selected

  [MAIN] `phase2_new_user_pool`  别名 `n`
    用到字段：dt, new_user_id, rn
    过滤条件：WHERE n.rn <= c.add_cnt

  [MAIN] `phase2_need_cnt`  别名 `c`
    用到字段：dt, add_cnt
    过滤条件：WHERE n.rn <= c.add_cnt

### CTE: phase2_user_map

  [MAIN] `phase2_old_users_selected`  别名 `o`
    用到字段：dt, raw_user_id, rn

  [MAIN] `phase2_new_users_selected`  别名 `n`
    用到字段：new_user_id, dt, rn

### CTE: phase2_decision

  [MAIN] `old_iap_orders`  别名 `o`
    用到字段：dt, md5_key, raw_user_id, pay_amt

  [MAIN] `phase2_user_map`  别名 `m`
    用到字段：fixed_user_id, dt, raw_user_id

### CTE: final_decision_raw

  [MAIN] `phase1_decision`
    用到字段：dt, md5_key, raw_user_id, fixed_user_id

  [MAIN] `phase2_decision`
    用到字段：dt, md5_key, raw_user_id, fixed_user_id

### CTE: final_decision_dedup

  [MAIN] `final_decision_raw`  别名 `f`
    用到字段：*, dt, md5_key, fixed_user_id

## 最终 SELECT 血缘

  [MAIN] `final_decision_dedup`

**全部来源表**：ads.ads_bs_day_report_v3 | params | day_report | ads.ads_wide_user_create_v3_1d | dwm.dwm_trade_user_order_1d | new_reg | paid_users_any | orders_iap_paid | old_iap_orders | day_target | new_users_nonpayer | old_user_agg | avail | picked_new_users | final_target | picked_old_users | phase1_old_users | phase1_new_users | phase1_user_map | phase1_decision | phase1_amt | remaining_need | phase2_old_user_pool | phase2_old_users_selected | phase2_new_user_pool | phase2_need_cnt | phase2_new_users_selected | phase2_user_map | phase2_decision | final_decision_raw | final_decision_dedup