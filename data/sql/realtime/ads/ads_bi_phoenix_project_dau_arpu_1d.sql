insert overwrite  ads.ads_bi_phoenix_project_dau_arpu_1d
 
WITH params AS (
  SELECT
    '2025-04-19' AS start_dt,
     date(date_add(current_date(),-1)) AS end_dt
),

/* 1) DAU 基础人群（按天去重） */
active_user_day AS (
  SELECT
    a.dt  AS dt,
    a.user_id  AS user_id
  FROM dwm.dwm_user_wide_active_1d a
  JOIN params p
    ON a.dt  BETWEEN p.start_dt AND p.end_dt
  WHERE a.user_id IS NOT NULL
  GROUP BY a.dt , a.user_id 
),

/* 2) 订阅订单（按天-用户聚合） */
sub_order_user_day AS (
  SELECT
    s.dt  AS dt,
    s.user_id  AS user_id,
    SUM(s.pay_amt) AS sub_revenue
  FROM dwm.dwm_trade_user_subscribe_1d s
  JOIN params p
    ON s.dt  BETWEEN p.start_dt AND p.end_dt
  WHERE s.status IN (1, 2, 5)
    AND s.user_id IS NOT NULL
  GROUP BY s.dt, s.user_id 
),

/* 3) 内购订单（按天-用户聚合） */
iap_order_user_day AS (
  SELECT
    o.dt  AS dt,
    o.user_id  AS user_id,
    SUM(o.pay_amt) AS iap_revenue
  FROM dwm.dwm_trade_user_order_1d o
  JOIN params p
    ON o.dt  BETWEEN p.start_dt AND p.end_dt
  WHERE o.order_status IN (2, 5)
    AND o.user_id IS NOT NULL
  GROUP BY o.dt , o.user_id 
),

/* 3.1) 内购首充日期（用于“历史有过充值”的DAU口径） */
iap_first_pay_user AS (
  SELECT
    o.user_id  AS user_id,
    MIN(o.dt ) AS first_iap_dt
  FROM dwm.dwm_trade_user_order_1d o
  JOIN params p
    ON o.dt  <= p.end_dt
  WHERE o.order_status IN (2, 5)
    AND o.user_id IS NOT NULL
  GROUP BY o.user_id 
),

/* 4) 广告收入（按天-用户聚合） */
ad_user_day AS (
  SELECT
    r.dt  AS dt,
    r.user_id  AS user_id,
    SUM(r.ecpm) AS ad_revenue
  FROM dwm.dwm_ad_user_ad_revenue_1d r
  JOIN params p
    ON r.dt  BETWEEN p.start_dt AND p.end_dt
  WHERE r.user_id IS NOT NULL
    AND r.ecpm > 0
  GROUP BY r.dt , r.user_id 
),

/* 5) 订阅在期区间（覆盖统计窗口） */
sub_valid_span AS (
  SELECT
    s.user_id  AS user_id,
    date(s.start_time)  AS start_dt,
    date(s.end_time)  AS end_dt
  FROM dwd.dwd_trade_subscription_user_view s
  JOIN params p
    ON date(s.end_time) >= date(p.start_dt)
   AND date(s.start_time) <= date(p.end_dt)
  WHERE s.user_id IS NOT NULL
  GROUP BY
    s.user_id ,
    date(s.start_time) ,
    date(s.end_time) 
),

/* 6) 订阅在期DAU：当天活跃且订阅在期 */
sub_member_day AS (
  SELECT
    a.dt,
    a.user_id
  FROM active_user_day a
  JOIN sub_valid_span v
    ON a.user_id = v.user_id
   AND a.dt BETWEEN v.start_dt AND v.end_dt
  GROUP BY a.dt, a.user_id
),

/* 6.1) 历史内购DAU：当天活跃且截至当天有过内购充值 */
iap_paid_member_day AS (
  SELECT
    a.dt,
    a.user_id
  FROM active_user_day a
  JOIN iap_first_pay_user p
    ON a.user_id = p.user_id
   AND a.dt >= p.first_iap_dt
  GROUP BY a.dt, a.user_id
),

/* 7) DAU 用户打标
   - has_sub_member: 当天活跃且订阅在期（老板要的订阅DAU）
   - has_iap_paid: 当天活跃且截至当天有过内购充值（老板要的内购充值DAU）
   - has_sub_order / has_iap_order: 当天订单口径（用于对照） */
dau_user_flag AS (
  SELECT
    a.dt,
    a.user_id,
    CASE WHEN m.user_id IS NOT NULL THEN 1 ELSE 0 END AS has_sub_member,
    CASE WHEN p.user_id IS NOT NULL THEN 1 ELSE 0 END AS has_iap_paid,
    CASE WHEN s.user_id IS NOT NULL THEN 1 ELSE 0 END AS has_sub_order,
    CASE WHEN i.user_id IS NOT NULL THEN 1 ELSE 0 END AS has_iap_order,
    CASE WHEN m.user_id IS NOT NULL OR p.user_id IS NOT NULL THEN 1 ELSE 0 END AS has_pay_user,
    CASE WHEN s.user_id IS NOT NULL OR i.user_id IS NOT NULL THEN 1 ELSE 0 END AS has_pay_order
  FROM active_user_day a
  LEFT JOIN (
    SELECT DISTINCT dt, user_id
    FROM sub_member_day
  ) m
    ON a.dt = m.dt
   AND a.user_id = m.user_id
  LEFT JOIN (
    SELECT DISTINCT dt, user_id
    FROM iap_paid_member_day
  ) p
    ON a.dt = p.dt
   AND a.user_id = p.user_id
  LEFT JOIN (
    SELECT DISTINCT dt, user_id
    FROM sub_order_user_day
  ) s
    ON a.dt = s.dt
   AND a.user_id = s.user_id
  LEFT JOIN (
    SELECT DISTINCT dt, user_id
    FROM iap_order_user_day
  ) i
    ON a.dt = i.dt
   AND a.user_id = i.user_id
),

/* 8) 三类用户数（DAU口径，订阅/内购可重叠） */
user_cnt_day AS (
  SELECT
    dt,
    COUNT(1) AS dau,
    SUM(has_sub_member) AS sub_user_cnt,       -- 在期订阅DAU
    SUM(has_iap_paid) AS iap_user_cnt,         -- 历史有内购充值DAU（新口径）
    SUM(CASE WHEN has_pay_user = 1 OR has_pay_order = 1 THEN 1 ELSE 0 END) AS pay_user_cnt, -- 付费DAU并集（新旧口径并集）
    SUM(has_sub_order) AS sub_order_user_cnt,  -- 当天订阅下单DAU（旧口径）
    SUM(has_iap_order) AS iap_order_user_cnt,  -- 当天内购下单DAU（旧口径）
    SUM(has_pay_order) AS pay_order_user_cnt,  -- 当天任意付费下单DAU（旧口径）
    SUM(CASE WHEN has_sub_member = 0 AND has_iap_paid = 0 AND has_pay_order = 0 THEN 1 ELSE 0 END) AS free_user_cnt
  FROM dau_user_flag
  GROUP BY dt
),

/* 9) 三类收入（收入仍按订单表全量） */
sub_rev_day AS (
  SELECT
    dt,
    SUM(sub_revenue) AS sub_revenue
  FROM sub_order_user_day
  GROUP BY dt
),

iap_rev_day AS (
  SELECT
    dt,
    SUM(iap_revenue) AS iap_revenue
  FROM iap_order_user_day
  GROUP BY dt
),

/* 免费用户收入：免费DAU用户对应的广告收入 */
free_rev_day AS (
  SELECT
    t.dt,
    SUM(COALESCE(a.ad_revenue, 0)) AS free_revenue
  FROM dau_user_flag t
  LEFT JOIN ad_user_day a
    ON t.dt = a.dt
   AND t.user_id = a.user_id
  WHERE t.has_sub_member = 0
    AND t.has_iap_paid = 0
    AND t.has_pay_order = 0
  GROUP BY t.dt
),

all_day AS (
  SELECT dt FROM user_cnt_day
  UNION
  SELECT dt FROM sub_rev_day
  UNION
  SELECT dt FROM iap_rev_day
  UNION
  SELECT dt FROM free_rev_day
)

SELECT
  d.dt,

  COALESCE(u.dau, 0) AS dau,
  COALESCE(u.sub_user_cnt, 0) AS sub_user_cnt,               -- 在期订阅DAU（新口径）
  COALESCE(u.iap_user_cnt, 0) AS iap_user_cnt,               -- 历史有内购充值DAU（新口径）
  COALESCE(u.pay_user_cnt, 0) AS pay_user_cnt,               -- 付费DAU并集（新旧口径并集）
  COALESCE(u.sub_order_user_cnt, 0) AS sub_order_user_cnt,   -- 当天订阅下单DAU（旧口径）
  COALESCE(u.iap_order_user_cnt, 0) AS iap_order_user_cnt,   -- 当天内购下单DAU（旧口径）
  COALESCE(u.pay_order_user_cnt, 0) AS pay_order_user_cnt,   -- 当天任意付费下单DAU（旧口径）
  COALESCE(u.free_user_cnt, 0) AS free_user_cnt,

  COALESCE(s.sub_revenue, 0) AS sub_revenue,
  COALESCE(i.iap_revenue, 0) AS iap_revenue,
  COALESCE(f.free_revenue, 0) AS free_revenue,

  COALESCE(u.sub_user_cnt, 0) / IF(COALESCE(u.dau, 0) = 0, NULL, COALESCE(u.dau, 0)) AS sub_share,
  COALESCE(u.iap_user_cnt, 0) / IF(COALESCE(u.dau, 0) = 0, NULL, COALESCE(u.dau, 0)) AS iap_share,
  COALESCE(u.pay_user_cnt, 0) / IF(COALESCE(u.dau, 0) = 0, NULL, COALESCE(u.dau, 0)) AS pay_share,
  COALESCE(u.iap_order_user_cnt, 0) / IF(COALESCE(u.dau, 0) = 0, NULL, COALESCE(u.dau, 0)) AS iap_order_share,
  COALESCE(u.pay_order_user_cnt, 0) / IF(COALESCE(u.dau, 0) = 0, NULL, COALESCE(u.dau, 0)) AS pay_order_share,
  COALESCE(u.free_user_cnt, 0) / IF(COALESCE(u.dau, 0) = 0, NULL, COALESCE(u.dau, 0)) AS free_share,

  COALESCE(s.sub_revenue, 0) / IF(COALESCE(u.sub_user_cnt, 0) = 0, NULL, COALESCE(u.sub_user_cnt, 0)) AS sub_arpu,
  COALESCE(s.sub_revenue, 0) / IF(COALESCE(u.sub_order_user_cnt, 0) = 0, NULL, COALESCE(u.sub_order_user_cnt, 0)) AS sub_arppu_order,
  COALESCE(i.iap_revenue, 0) / IF(COALESCE(u.iap_user_cnt, 0) = 0, NULL, COALESCE(u.iap_user_cnt, 0)) AS iap_arpu,
  COALESCE(i.iap_revenue, 0) / IF(COALESCE(u.iap_order_user_cnt, 0) = 0, NULL, COALESCE(u.iap_order_user_cnt, 0)) AS iap_arppu_order,
  COALESCE(f.free_revenue, 0) / IF(COALESCE(u.free_user_cnt, 0) = 0, NULL, COALESCE(u.free_user_cnt, 0)) AS free_arpu,
  now() as etl_tm

FROM all_day d
LEFT JOIN user_cnt_day u
  ON d.dt = u.dt
LEFT JOIN sub_rev_day s
  ON d.dt = s.dt
LEFT JOIN iap_rev_day i
  ON d.dt = i.dt
LEFT JOIN free_rev_day f
  ON d.dt = f.dt
ORDER BY d.dt;


 
 
 
 
 
 /*
 
 
 
 
 CREATE TABLE `ads_bi_phoenix_project_dau_arpu_1d` (
  `dt` date NULL COMMENT "日期",
  `dau` int(11) NULL COMMENT "日活跃用户数",
  `sub_user_cnt` int(11) NULL COMMENT "在期订阅DAU（新口径）",
  `iap_user_cnt` int(11) NULL COMMENT "历史有内购充值DAU（新口径）",
  `pay_user_cnt` int(11) NULL COMMENT "付费DAU并集（新旧口径并集）",
  `sub_order_user_cnt` int(11) NULL COMMENT "当天订阅下单DAU（旧口径）",
  `iap_order_user_cnt` int(11) NULL COMMENT "当天内购下单DAU（旧口径）",
  `pay_order_user_cnt` int(11) NULL COMMENT "当天任意付费下单DAU（旧口径）",
  `free_user_cnt` int(11) NULL COMMENT "免费用户DAU",
  `sub_revenue` decimal(20, 6) NULL COMMENT "订阅收入金额",
  `iap_revenue` decimal(20, 6) NULL COMMENT "内购收入金额",
  `free_revenue` decimal(20, 6) NULL COMMENT "免费变现收入金额",
  `sub_share` decimal(20, 6) NULL COMMENT "订阅用户占比",
  `iap_share` decimal(20, 6) NULL COMMENT "内购用户占比",
  `pay_share` decimal(20, 6) NULL COMMENT "付费用户占比",
  `iap_order_share` decimal(20, 6) NULL COMMENT "当天内购下单用户占比",
  `pay_order_share` decimal(20, 6) NULL COMMENT "当天任意付费下单用户占比",
  `free_share` decimal(20, 6) NULL COMMENT "免费用户占比",
  `sub_arpu` decimal(20, 6) NULL COMMENT "订阅ARPU（基于sub_user_cnt）",
  `sub_arppu_order` decimal(20, 6) NULL COMMENT "订阅ARPPU（基于当天订阅下单用户）",
  `iap_arpu` decimal(20, 6) NULL COMMENT "内购ARPU（基于iap_user_cnt）",
  `iap_arppu_order` decimal(20, 6) NULL COMMENT "内购ARPPU（基于当天内购下单用户）",
  `free_arpu` decimal(20, 6) NULL COMMENT "免费ARPU（基于free_user_cnt）",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
DUPLICATE KEY(`dt`)
COMMENT "凤凰项目每日DAU与ARPU数据汇总"
DISTRIBUTED BY HASH(`dt`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3",
"storage_medium" = "SSD"
);

*/