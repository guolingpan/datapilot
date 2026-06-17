/* =========================================================
   关键修复：
   - fixed_user_id 必须是“当天完全没有任何成功付费单”的新用户
     （避免 fixed_user_id 本来就在订单表里出现 => 碰撞合并）
   ========================================================= */
INSERT overwrite  dwm.dwm_order_fix_decision_1d  partition(dt= '${date_var}')
WITH
/* ========== 0) 参数区（按天跑） ========== */
params AS (
  SELECT
    CAST('${date_var}' AS DATE) AS dt,
    1.36 AS iap_income_mult,
    1.15 AS new_pay_cnt_mult,
    '_seed' AS pick_seed
),

/* ========== 1) 从日汇总表拿当天新客侧的“原始口径” ========== */
day_report AS (
  SELECT
    r.dt AS dt,
    SUM(r.new_user_income_fix)   AS new_user_income_fix,
    SUM(r.new_ad_income_fix)     AS new_ad_income_fix,
    SUM(r.new_user_subscription) AS new_user_subscription,
    SUM(r.new_user_pay_count)    AS new_user_pay_count
  FROM ads.ads_bs_day_report_v3 r
  WHERE r.dt = '${date_var}'
  GROUP BY r.dt
),

/* ========== 2) 拆出“当天要补的缺口” ========== */
day_target AS (
  SELECT
    p.dt,
    GREATEST(dr.new_user_income_fix - dr.new_ad_income_fix - dr.new_user_subscription, 0) AS new_iap_raw,
    GREATEST(
      (p.iap_income_mult - 1.0) * (dr.new_user_income_fix - dr.new_ad_income_fix - dr.new_user_subscription),
      0
    ) AS target_add_iap_amt,
    CAST(
      CEIL(GREATEST((p.new_pay_cnt_mult - 1.0) * dr.new_user_pay_count, 0)) AS BIGINT
    ) AS target_add_payers
  FROM params p
  JOIN day_report dr
    ON dr.dt = p.dt
),

/* ========== 3) 当天新注册用户集合（过滤空值） ========== */
new_reg AS (
  SELECT
    CAST(dt AS DATE) AS dt,
    CAST(COALESCE(user_id, match_id) AS STRING) AS new_user_id
  FROM ads.ads_wide_user_create_v3_1d
  WHERE dt = '${date_var}'
    AND COALESCE(user_id, match_id) IS NOT NULL
    AND TRIM(CAST(COALESCE(user_id, match_id) AS STRING)) <> ''
),

/* ========== 4A) 【新增】当天“任意成功付费用户集合”（按你们充值人数口径） ========== */
/* 说明：这里不要再限制 order_type=1，因为碰撞往往来自订阅/其他付费单 */
paid_users_any AS (
  SELECT DISTINCT
    CAST(user_id AS STRING) AS user_id
  FROM dwm.dwm_trade_user_order_1d
  WHERE dt = '${date_var}'
    AND md5_key IS NOT NULL
    AND order_status IN (2, 5)
    AND pay_amt > 0
),

/* ========== 4B) 当天 IAP 成功订单（老用户订单池仍只迁 IAP） ========== */
orders_iap_paid AS (
  SELECT
    dt,
    md5_key,
    CAST(user_id AS STRING) AS user_id,
    pay_amt
  FROM dwm.dwm_trade_user_order_1d
  WHERE dt = '${date_var}'
    AND md5_key IS NOT NULL
    AND order_status IN (2, 5)
    AND (order_type IS NULL OR order_type = 1)
    AND pay_amt > 0
),

/* ========== 5) 【改】可用于“补人头”的新用户池：
   当天注册 & 当天【没有任何成功付费单】（IAP/订阅都排除，避免 fixed_user_id 撞车） ========== */
new_users_nonpayer AS (
  SELECT
    nr.dt,
    nr.new_user_id
  FROM new_reg nr
  LEFT JOIN paid_users_any pu
    ON pu.user_id = nr.new_user_id
  WHERE pu.user_id IS NULL
),

/* ========== 6) 老用户订单池：排除 raw_user_id 属于当天新注册 ========== */
old_iap_orders AS (
  SELECT
    o.dt,
    o.md5_key,
    o.user_id AS raw_user_id,
    o.pay_amt
  FROM orders_iap_paid o
  LEFT JOIN new_reg nr
    ON nr.dt = o.dt
   AND nr.new_user_id = o.user_id
  WHERE nr.new_user_id IS NULL
),

/* ========== 7) 老用户按“人”聚合：每个老用户当日订单数/总金额 ========== */
old_user_agg AS (
  SELECT
    dt,
    raw_user_id,
    COUNT(*) AS order_cnt,
    SUM(pay_amt) AS total_pay_amt
  FROM old_iap_orders
  WHERE raw_user_id IS NOT NULL
    AND TRIM(CAST(raw_user_id AS STRING)) <> ''
  GROUP BY dt, raw_user_id
),

/* ========== 8) 可用量限制：最终可迁移的人头 N ========== */
avail AS (
  SELECT
    t.dt,
    t.target_add_payers,
    t.target_add_iap_amt,
    (SELECT COUNT(*) FROM new_users_nonpayer) AS cnt_new_nonpayer,
    (SELECT COUNT(*) FROM old_user_agg)       AS cnt_old_users
  FROM day_target t
),
final_target AS (
  SELECT
    dt,
    target_add_iap_amt,
    target_add_payers,
    LEAST(target_add_payers, cnt_new_nonpayer, cnt_old_users) AS final_add_payers
  FROM avail
),

/* =======================================================================
   Phase 1：先补人头（按“人”迁移，不拆人）
   ======================================================================= */

/* 9.1 选出要变 payer 的新用户（稳定可复现；new_users_nonpayer 已保证“当天无任何付费”） */
picked_new_users AS (
  SELECT
    n.dt,
    n.new_user_id,
    ROW_NUMBER() OVER (
      PARTITION BY n.dt
      ORDER BY CRC32(CONCAT(CAST(n.new_user_id AS STRING), p.pick_seed)), n.new_user_id
    ) AS rn
  FROM new_users_nonpayer n
  JOIN params p
    ON p.dt = n.dt
),
phase1_new_users AS (
  SELECT
    p.dt,
    p.new_user_id,
    p.rn
  FROM picked_new_users p
  JOIN final_target ft
    ON ft.dt = p.dt
  WHERE p.rn <= ft.final_add_payers
),

/* 9.2 选出用于 Phase1 的老用户 raw_user_id（按当日总金额降序，固定） */
picked_old_users AS (
  SELECT
    a.dt,
    a.raw_user_id,
    a.total_pay_amt,
    a.order_cnt,
    ROW_NUMBER() OVER (
      PARTITION BY a.dt
      ORDER BY a.total_pay_amt DESC, a.raw_user_id
    ) AS rn
  FROM old_user_agg a
),
phase1_old_users AS (
  SELECT
    p.dt,
    p.raw_user_id,
    p.rn
  FROM picked_old_users p
  JOIN final_target ft
    ON ft.dt = p.dt
  WHERE p.rn <= ft.final_add_payers
),

/* 9.3 人级映射：老用户 ↔ 新用户（rn 对齐） */
phase1_user_map AS (
  SELECT
    o.dt,
    o.raw_user_id,
    n.new_user_id AS fixed_user_id,
    o.rn
  FROM phase1_old_users o
  JOIN phase1_new_users n
    ON n.dt = o.dt
   AND n.rn = o.rn
),

/* 9.4 订单级展开：迁移 Phase1 选中的老用户的【当日全部 IAP 订单】 */
phase1_decision AS (
  SELECT
    o.dt,
    o.md5_key,
    o.raw_user_id,
    m.fixed_user_id,
    o.pay_amt
  FROM old_iap_orders o
  JOIN phase1_user_map m
    ON m.dt = o.dt
   AND m.raw_user_id = o.raw_user_id
),

phase1_amt AS (
  SELECT dt, SUM(pay_amt) AS phase1_add_amt
  FROM phase1_decision
  GROUP BY dt
),

/* =======================================================================
   Phase 2：再补金额（仍然不拆人）
   ======================================================================= */
remaining_need AS (
  SELECT
    t.dt,
    t.target_add_iap_amt,
    COALESCE(a.phase1_add_amt, 0) AS phase1_add_amt,
    GREATEST(t.target_add_iap_amt - COALESCE(a.phase1_add_amt, 0), 0) AS remaining_add_amt
  FROM day_target t
  LEFT JOIN phase1_amt a
    ON a.dt = t.dt
),

phase2_old_user_pool AS (
  SELECT
    a.dt,
    a.raw_user_id,
    a.total_pay_amt,
    a.order_cnt,
    ROW_NUMBER() OVER (
      PARTITION BY a.dt
      ORDER BY a.total_pay_amt DESC, a.raw_user_id
    ) AS rn
  FROM old_user_agg a
  LEFT JOIN phase1_old_users p1
    ON p1.dt = a.dt
   AND p1.raw_user_id = a.raw_user_id
  WHERE p1.raw_user_id IS NULL
),

phase2_old_users_selected AS (
  SELECT
    x.dt,
    x.raw_user_id,
    x.total_pay_amt,
    x.rn,
    x.running_amt
  FROM (
    SELECT
      p.*,
      SUM(p.total_pay_amt) OVER (
        PARTITION BY p.dt
        ORDER BY p.total_pay_amt DESC, p.raw_user_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
      ) AS running_amt
    FROM phase2_old_user_pool p
  ) x
  JOIN remaining_need r
    ON r.dt = x.dt
  WHERE r.remaining_add_amt > 0
    AND (
      x.running_amt <= r.remaining_add_amt
      OR (x.running_amt > r.remaining_add_amt AND (x.running_amt - x.total_pay_amt) < r.remaining_add_amt)
    )
),

phase2_need_cnt AS (
  SELECT dt, COUNT(*) AS add_cnt
  FROM phase2_old_users_selected
  GROUP BY dt
),

/* Phase2 新用户池：仍然来自 new_users_nonpayer（已排除“当天任何付费”），再排除 Phase1 已选 */
phase2_new_user_pool AS (
  SELECT
    p.dt,
    p.new_user_id,
    ROW_NUMBER() OVER (
      PARTITION BY p.dt
      ORDER BY CRC32(CONCAT(CAST(p.new_user_id AS STRING), pms.pick_seed, '_p2')), p.new_user_id
    ) AS rn
  FROM new_users_nonpayer p
  JOIN params pms
    ON pms.dt = p.dt
  LEFT JOIN phase1_new_users p1
    ON p1.dt = p.dt
   AND p1.new_user_id = p.new_user_id
  WHERE p1.new_user_id IS NULL
),

phase2_new_users_selected AS (
  SELECT
    n.dt,
    n.new_user_id,
    n.rn
  FROM phase2_new_user_pool n
  JOIN phase2_need_cnt c
    ON c.dt = n.dt
  WHERE n.rn <= c.add_cnt
),

phase2_user_map AS (
  SELECT
    o.dt,
    o.raw_user_id,
    n.new_user_id AS fixed_user_id
  FROM phase2_old_users_selected o
  JOIN phase2_new_users_selected n
    ON n.dt = o.dt
   AND n.rn = o.rn
),

phase2_decision AS (
  SELECT
    o.dt,
    o.md5_key,
    o.raw_user_id,
    m.fixed_user_id,
    o.pay_amt
  FROM old_iap_orders o
  JOIN phase2_user_map m
    ON m.dt = o.dt
   AND m.raw_user_id = o.raw_user_id
),

/* ========== 9.5 合并并按 md5_key 去重 ========== */
final_decision_raw AS (
  SELECT dt, md5_key, raw_user_id, fixed_user_id FROM phase1_decision
  UNION ALL
  SELECT dt, md5_key, raw_user_id, fixed_user_id FROM phase2_decision
),
final_decision_dedup AS (
  SELECT dt, md5_key, raw_user_id, fixed_user_id
  FROM (
    SELECT
      f.*,
      ROW_NUMBER() OVER (
        PARTITION BY f.dt, f.md5_key
        ORDER BY f.fixed_user_id
      ) AS rn
    FROM final_decision_raw f
  ) x
  WHERE x.rn = 1
)

/* ========== 9.6 first-wins ========== */
SELECT
  dt,
  md5_key,
  raw_user_id,
  fixed_user_id
FROM final_decision_dedup