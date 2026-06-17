-- 非净（StarRocks 版本，按注册月；保留同一用户的多注册日）
-- 在“分月新用户回本预测”的基础 SQL 上，补齐月度消耗，直接输出 ROI30~ROI300 底表
insert overwrite ads.ads_reg_month_roi_payback_snapshot_1d partition(dt='${date_var}')
WITH const AS (
  SELECT
    TO_DATE('2025-04-19') AS obs_begin,
    TO_DATE('${date_var}') AS obs_end
),

/* 1) 新增用户去重：同一用户同一天去重，不同注册日都保留 */
new_user_dedup AS (
  SELECT DISTINCT
      CAST(COALESCE(a.user_id, a.match_id) AS VARCHAR) AS user_id,
      TO_DATE(a.dt) AS reg_dt
  FROM ads.ads_wide_user_create_v3_1d a
  CROSS JOIN const c
  WHERE TO_DATE(a.dt) BETWEEN c.obs_begin AND c.obs_end
),

new_user AS (
  SELECT
      user_id,
      reg_dt,
      DATE_FORMAT(reg_dt, '%Y-%m') AS reg_month,
      LEAD(reg_dt) OVER (
        PARTITION BY user_id
        ORDER BY reg_dt
      ) AS next_reg_dt
  FROM new_user_dedup
),

/* 2) 交易收入（订单 + 订阅）统一为交易事实 */
order_txn AS (
  SELECT
      TO_DATE(o.dt)              AS dt,
      CAST(o.user_id AS VARCHAR) AS user_id,
      SUM(o.pay_amt)             AS amt
  FROM dwm.dwm_trade_user_order_1d o
  CROSS JOIN const c
  WHERE TO_DATE(o.dt) BETWEEN c.obs_begin AND c.obs_end
    AND CAST(o.order_status AS VARCHAR) IN ('2', '5')
  GROUP BY TO_DATE(o.dt), CAST(o.user_id AS VARCHAR)
),

sub_txn AS (
  SELECT
      TO_DATE(s.dt)              AS dt,
      CAST(s.user_id AS VARCHAR) AS user_id,
      SUM(s.pay_amt)             AS amt
  FROM dwm.dwm_trade_user_subscribe_1d s
  CROSS JOIN const c
  WHERE TO_DATE(s.dt) BETWEEN c.obs_begin AND c.obs_end
    AND CAST(s.status AS VARCHAR) IN ('1', '2', '5')
  GROUP BY TO_DATE(s.dt), CAST(s.user_id AS VARCHAR)
),

txn_union AS (
  SELECT dt, user_id, amt FROM order_txn
  UNION ALL
  SELECT dt, user_id, amt FROM sub_txn
),

trade_revenue AS (
  SELECT dt, user_id, SUM(amt) AS pay_amt
  FROM txn_union
  GROUP BY dt, user_id
),

/* 3) 广告收入 */
ad_revenue AS (
  SELECT
      TO_DATE(a.dt)              AS dt,
      CAST(a.user_id AS VARCHAR) AS user_id,
      SUM(a.ecpm)                AS pay_amt
  FROM dwm.dwm_ad_user_ad_revenue_1d a
  CROSS JOIN const c
  WHERE TO_DATE(a.dt) BETWEEN c.obs_begin AND c.obs_end
  GROUP BY TO_DATE(a.dt), CAST(a.user_id AS VARCHAR)
),

/* 4) 合并交易 + 广告到 user-day 粒度 */
user_income AS (
  SELECT dt, user_id, SUM(pay_amt) AS pay_amt
  FROM (
    SELECT dt, user_id, pay_amt FROM trade_revenue
    UNION ALL
    SELECT dt, user_id, pay_amt FROM ad_revenue
  ) t
  GROUP BY dt, user_id
),

/* 5) 计算注册后 1~12 个月的累计收入
   注意：同一用户多次注册时，每笔收入只归到当前 reg_dt 到下一次 reg_dt 之前 */
user_window AS (
  SELECT
      n.reg_month,
      n.user_id,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 1)  THEN u.pay_amt ELSE 0 END) AS rev_1m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 2)  THEN u.pay_amt ELSE 0 END) AS rev_2m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 3)  THEN u.pay_amt ELSE 0 END) AS rev_3m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 4)  THEN u.pay_amt ELSE 0 END) AS rev_4m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 5)  THEN u.pay_amt ELSE 0 END) AS rev_5m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 6)  THEN u.pay_amt ELSE 0 END) AS rev_6m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 7)  THEN u.pay_amt ELSE 0 END) AS rev_7m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 8)  THEN u.pay_amt ELSE 0 END) AS rev_8m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 9)  THEN u.pay_amt ELSE 0 END) AS rev_9m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 10) THEN u.pay_amt ELSE 0 END) AS rev_10m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 11) THEN u.pay_amt ELSE 0 END) AS rev_11m,
      SUM(CASE WHEN u.dt >= n.reg_dt AND u.dt <= c.obs_end AND u.dt < ADD_MONTHS(n.reg_dt, 12) THEN u.pay_amt ELSE 0 END) AS rev_12m
  FROM new_user n
  CROSS JOIN const c
  LEFT JOIN user_income u
    ON u.user_id = n.user_id
   AND u.dt >= n.reg_dt
   AND u.dt <= c.obs_end
   AND (n.next_reg_dt IS NULL OR u.dt < n.next_reg_dt)
  GROUP BY n.reg_month, n.user_id, n.reg_dt, c.obs_end
),

/* 6) 按注册月聚合 */
cohort_agg AS (
  SELECT
      reg_month,
      COUNT(*)     AS new_user_cnt,
      SUM(rev_1m)  AS income_1m,
      SUM(rev_2m)  AS income_2m,
      SUM(rev_3m)  AS income_3m,
      SUM(rev_4m)  AS income_4m,
      SUM(rev_5m)  AS income_5m,
      SUM(rev_6m)  AS income_6m,
      SUM(rev_7m)  AS income_7m,
      SUM(rev_8m)  AS income_8m,
      SUM(rev_9m)  AS income_9m,
      SUM(rev_10m) AS income_10m,
      SUM(rev_11m) AS income_11m,
      SUM(rev_12m) AS income_12m
  FROM user_window
  GROUP BY reg_month
),

/* 7) 月度消耗：和 cohort 一样按观测窗口截断，所以首尾月是窗口内口径 */
spend_month AS (
  SELECT
      DATE_FORMAT(DATE_TRUNC('month', CAST(bs.dt AS DATE)), '%Y-%m') AS reg_month,
      SUM(bs.cost_amt) AS month_spend,
      SUM(bs.cost_net_amt) AS month_spend_net
  FROM dwm.dwm_ad_advert_place_cost_1d bs
  CROSS JOIN const c
  WHERE CAST(bs.dt AS DATE) BETWEEN c.obs_begin AND c.obs_end
  GROUP BY 1
)

SELECT
  c.obs_end AS `as_of_date`,
  a.reg_month AS `注册月`,
  a.new_user_cnt AS `新增人数`,
  COALESCE(s.month_spend, 0) AS `月度消耗`,
  COALESCE(s.month_spend_net, 0) AS `净月度消耗`,
  a.income_1m AS `注册后1个月累计收入`,
  a.income_2m AS `注册后2个月累计收入`,
  a.income_3m AS `注册后3个月累计收入`,
  a.income_4m AS `注册后4个月累计收入`,
  a.income_5m AS `注册后5个月累计收入`,
  a.income_6m AS `注册后6个月累计收入`,
  a.income_7m AS `注册后7个月累计收入`,
  a.income_8m AS `注册后8个月累计收入`,
  a.income_9m AS `注册后9个月累计收入`,
  a.income_10m AS `注册后10个月累计收入`,
  a.income_11m AS `注册后11个月累计收入`,
  a.income_12m AS `注册后12个月累计收入`,
  ROUND(a.income_1m / NULLIF(s.month_spend, 0), 4) AS `ROI30`,
  ROUND(a.income_2m / NULLIF(s.month_spend, 0), 4) AS `ROI60`,
  ROUND(a.income_3m / NULLIF(s.month_spend, 0), 4) AS `ROI90`,
  ROUND(a.income_4m / NULLIF(s.month_spend, 0), 4) AS `ROI120`,
  ROUND(a.income_5m / NULLIF(s.month_spend, 0), 4) AS `ROI150`,
  ROUND(a.income_6m / NULLIF(s.month_spend, 0), 4) AS `ROI180`,
  ROUND(a.income_7m / NULLIF(s.month_spend, 0), 4) AS `ROI210`,
  ROUND(a.income_8m / NULLIF(s.month_spend, 0), 4) AS `ROI240`,
  ROUND(a.income_9m / NULLIF(s.month_spend, 0), 4) AS `ROI270`,
  ROUND(a.income_10m / NULLIF(s.month_spend, 0), 4) AS `ROI300`,
  ROUND(a.income_11m / NULLIF(s.month_spend, 0), 4) AS `ROI330`,
  ROUND(a.income_12m / NULLIF(s.month_spend, 0), 4) AS `ROI360`,
  now() as etl_tm
FROM cohort_agg a
CROSS JOIN const c
LEFT JOIN spend_month s
  ON a.reg_month = s.reg_month
ORDER BY a.reg_month;

/**
-- 建表语句：按 as_of_date 保留每日 cohort 回本快照
CREATE TABLE IF NOT EXISTS ads.ads_reg_month_roi_payback_snapshot_1d (
  `dt` date NOT NULL COMMENT '快照日期，对应本次调度观察截止日',
  `reg_month` varchar(7) NOT NULL COMMENT '注册月，格式 yyyy-MM',
  `new_user_cnt` bigint(20) NULL COMMENT '新增人数',
  `month_spend` decimal(20,6) NULL COMMENT '月度消耗',
  `month_spend_net` double NULL COMMENT '净月度消耗',
  `income_1m` decimal(20,6) NULL COMMENT '注册后1个月累计收入',
  `income_2m` decimal(20,6) NULL COMMENT '注册后2个月累计收入',
  `income_3m` decimal(20,6) NULL COMMENT '注册后3个月累计收入',
  `income_4m` decimal(20,6) NULL COMMENT '注册后4个月累计收入',
  `income_5m` decimal(20,6) NULL COMMENT '注册后5个月累计收入',
  `income_6m` decimal(20,6) NULL COMMENT '注册后6个月累计收入',
  `income_7m` decimal(20,6) NULL COMMENT '注册后7个月累计收入',
  `income_8m` decimal(20,6) NULL COMMENT '注册后8个月累计收入',
  `income_9m` decimal(20,6) NULL COMMENT '注册后9个月累计收入',
  `income_10m` decimal(20,6) NULL COMMENT '注册后10个月累计收入',
  `income_11m` decimal(20,6) NULL COMMENT '注册后11个月累计收入',
  `income_12m` decimal(20,6) NULL COMMENT '注册后12个月累计收入',
  `roi30` decimal(20,6) NULL COMMENT '注册后1个月累计收入/月度消耗',
  `roi60` decimal(20,6) NULL COMMENT '注册后2个月累计收入/月度消耗',
  `roi90` decimal(20,6) NULL COMMENT '注册后3个月累计收入/月度消耗',
  `roi120` decimal(20,6) NULL COMMENT '注册后4个月累计收入/月度消耗',
  `roi150` decimal(20,6) NULL COMMENT '注册后5个月累计收入/月度消耗',
  `roi180` decimal(20,6) NULL COMMENT '注册后6个月累计收入/月度消耗',
  `roi210` decimal(20,6) NULL COMMENT '注册后7个月累计收入/月度消耗',
  `roi240` decimal(20,6) NULL COMMENT '注册后8个月累计收入/月度消耗',
  `roi270` decimal(20,6) NULL COMMENT '注册后9个月累计收入/月度消耗',
  `roi300` decimal(20,6) NULL COMMENT '注册后10个月累计收入/月度消耗',
  `roi330` decimal(20,6) NULL COMMENT '注册后11个月累计收入/月度消耗',
  `roi360` decimal(20,6) NULL COMMENT '注册后12个月累计收入/月度消耗',
  etl_tm   datetime     comment '处理时间'
) ENGINE=OLAP
PRIMARY KEY(`dt`, `reg_month`)
PARTITION BY date_trunc('day', `dt`)
DISTRIBUTED BY HASH(`reg_month`) BUCKETS 1
PROPERTIES (
  "compression" = "ZSTD",
  "enable_persistent_index" = "false",
  "fast_schema_evolution" = "true",
  "replicated_storage" = "true",
  "replication_num" = "3"
);

 */
