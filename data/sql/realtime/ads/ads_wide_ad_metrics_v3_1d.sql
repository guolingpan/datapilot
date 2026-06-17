-- =====================================================
-- ADS层：广告指标多维分析宽表 v3 - 日跑装载SQL（增量模式）
-- 表名：ads.ads_wide_ad_metrics_v3_1d
-- 执行方式：T+1 分区增量写入，支持调度参数 ${date_var}
--
-- 无中间表；基表 + 维表 + 广告事实 CTE，再在 grain_roll 内拼明细并 GROUPING SETS：
--   ① base_user_create_v3_1d：仅来自 ads_wide_user_create_v3_1d 的首归因行（基表）。
--   ② active_users_stat_day：当日 DWM 活跃 user_id 集（与 ee 子查询 a 一致，event_name 含 interactive）。
--   ③ user_dim_active：基表 LEFT JOIN ②，is_active 定义同 ee。
--   ④ ad_fact_by_placement：三 DWM 表 UNION 后按 dt×user×ad_placement 汇总。
--   ⑤ grain_roll：子查询「user_dim_active LEFT JOIN ad_fact」展开维度列，再 GROUP BY GROUPING SETS，同时产出
--        · 12 维粒度（切片 DAU、名称等）
--        · 14 维粒度（切片×场景×广告位指标）
--      用 grouping(ad_scene_type)、grouping(ad_placement) 区分行类型。
--   ⑥ 最终 SELECT：grain_roll 自连接 — f 取 14 维行（含无广告占位 COALESCE），b 取 12 维行。
--   全站「归因后活跃」人数 = COUNT(*) FROM user_dim_active WHERE is_active=1；目标列 dau 为切片 bitmap。
--
-- 说明：若 EXPLAIN 仍把 grain_roll 展开成两份，则 GROUPING SETS 子树仍可能重复；以 EXPLAIN 为准。
--       与「agg_ad / agg_dau 两次 FROM 同一 CTE」相比，本写法把两种 GROUP BY 合并进一次 GROUPING SETS。
--
-- 结构：14 维行含无广告占位（COALESCE）；与 12 维行 INNER JOIN 同切片 dau
-- 超时：SET query_timeout ≥ 3600
-- =====================================================

SET query_timeout = 3600;

DELETE FROM ads.ads_wide_ad_metrics_v3_1d WHERE dt = '${date_var}';

INSERT INTO ads.ads_wide_ad_metrics_v3_1d (
  `dt`,
  `dim_hash`,
  `country_code`,
  `platform`,
  `app_language`,
  `app_version`,
  `channel`,
  `user_type`,
  `short_play_code`,
  `campaign_id`,
  `optimizer_group_id`,
  `optimizer`,
  `invest`,
  `ad_scene_type`,
  `ad_placement`,
  `short_play_name`,
  `campaign_name`,
  `optimizer_group_name`,
  `dau`,
  `ad_revenue`,
  `impression_cnt`,
  `impression_uv`,
  `placement_show_cnt`,
  `placement_show_uv`,
  `impression_user_bitmap`,
  `placement_show_user_bitmap`,
  `etl_tm`
)
WITH
base_user_create_v3_1d AS (
  SELECT
    x.user_id,
    x.match_id,
    x.country_code,
    x.platform,
    x.os_version,
    x.app_language,
    x.channel,
    x.short_play_code,
    x.short_play_name,
    x.campaign_id,
    x.campaign_name,
    x.optimizer_group_id,
    x.optimizer_group_name,
    x.optimizer,
    x.invest,
    CASE
      WHEN x.reg_tm IS NOT NULL AND x.first_attr_dt IS NOT NULL THEN GREATEST(DATE(x.reg_tm), x.first_attr_dt)
      WHEN x.reg_tm IS NOT NULL THEN DATE(x.reg_tm)
      ELSE x.first_attr_dt
    END AS ref_dt,
    COALESCE(x.user_id, x.match_id) AS uid_key
  FROM (
    SELECT
      c.user_id,
      c.match_id,
      c.country_code,
      c.platform,
      c.os_version,
      c.app_language,
      c.channel,
      c.short_play_code,
      c.short_play_name,
      c.campaign_id,
      c.campaign_name,
      c.optimizer_group_id,
      c.optimizer_group_name,
      c.optimizer,
      c.invest,
      c.reg_tm,
      c.dt AS first_attr_dt,
      ROW_NUMBER() OVER (
        PARTITION BY COALESCE(c.user_id, c.match_id)
        ORDER BY c.dt ASC
      ) AS rn
    FROM ads.ads_wide_user_create_v3_1d c
    WHERE c.dt <= '${date_var}'
  ) x
  WHERE x.rn = 1
),
active_users_stat_day AS (
  SELECT user_id
  FROM dwm.dwm_user_wide_active_1d
  WHERE dt = '${date_var}'
    AND user_id IS NOT NULL
    AND event_name IN ('app_start', 'app_launch', 'interactive')
  GROUP BY user_id
),
user_dim_active AS (
  SELECT
    d.uid_key,
    d.country_code,
    d.platform,
    d.os_version,
    d.app_language,
    d.channel,
    d.short_play_code,
    d.short_play_name,
    d.campaign_id,
    d.campaign_name,
    d.optimizer_group_id,
    d.optimizer_group_name,
    d.optimizer,
    d.invest,
    d.ref_dt,
    CASE WHEN a.user_id IS NOT NULL THEN 1 ELSE 0 END AS is_active
  FROM base_user_create_v3_1d d
  LEFT JOIN active_users_stat_day a ON a.user_id = d.uid_key
),
ad_fact_by_placement AS (
  SELECT
    t.dt,
    t.user_id,
    t.ad_placement,
    SUM(t.ad_revenue) AS ad_revenue,
    SUM(t.impression_cnt) AS impression_cnt,
    SUM(t.placement_show_cnt) AS placement_show_cnt
  FROM (
    SELECT
      r.dt,
      r.user_id,
      r.ad_placement,
      SUM(COALESCE(r.ecpm, 0)) AS ad_revenue,
      CAST(0 AS decimal(20, 6)) AS impression_cnt,
      CAST(0 AS decimal(20, 6)) AS placement_show_cnt
    FROM dwm.dwm_ad_user_ad_revenue_1d r
    WHERE r.dt = '${date_var}'
    GROUP BY r.dt, r.user_id, r.ad_placement
    UNION ALL
    SELECT
      i.dt,
      i.user_id,
      i.ad_placement,
      CAST(0 AS decimal(20, 6)) AS ad_revenue,
      SUM(COALESCE(i.show_cnt, 0)) AS impression_cnt,
      CAST(0 AS decimal(20, 6)) AS placement_show_cnt
    FROM dwm.dwm_ad_user_ad_real_impressions_1d i
    WHERE i.dt = '${date_var}'
    GROUP BY i.dt, i.user_id, i.ad_placement
    UNION ALL
    SELECT
      p.dt,
      p.user_id,
      p.ad_placement,
      CAST(0 AS decimal(20, 6)) AS ad_revenue,
      CAST(0 AS decimal(20, 6)) AS impression_cnt,
      SUM(COALESCE(p.show_cnt, 0)) AS placement_show_cnt
    FROM dwm.dwm_ad_user_ad_placement_show_1d p
    WHERE p.dt = '${date_var}'
    GROUP BY p.dt, p.user_id, p.ad_placement
  ) t
  GROUP BY t.dt, t.user_id, t.ad_placement
),
grain_roll AS (
  SELECT
    ua.dt,
    ua.country_code,
    ua.platform,
    ua.app_language,
    ua.app_version,
    ua.channel,
    ua.user_type,
    ua.short_play_code,
    ua.campaign_id,
    ua.optimizer_group_id,
    ua.optimizer,
    ua.invest,
    ua.ad_scene_type,
    ua.ad_placement,
    grouping(ua.ad_scene_type) AS g_scene,
    grouping(ua.ad_placement) AS g_place,
    MAX(ua.short_play_name) AS short_play_name,
    MAX(ua.campaign_name) AS campaign_name,
    MAX(ua.optimizer_group_name) AS optimizer_group_name,
    -- 切片内 DAU：is_active=1 与 ee 计数用户一致，12 维 rollup 为 bitmap
    bitmap_union(CASE WHEN ua.is_active = 1 THEN to_bitmap(ua.user_id) END) AS dau,
    COALESCE(SUM(ua.ad_revenue), 0) AS ad_revenue,
    COALESCE(SUM(ua.impression_cnt), 0) AS impression_cnt,
    bitmap_union_count(ua.impression_user_bitmap) AS impression_uv,
    COALESCE(SUM(ua.placement_show_cnt), 0) AS placement_show_cnt,
    bitmap_union_count(ua.placement_show_user_bitmap) AS placement_show_uv,
    bitmap_union(ua.impression_user_bitmap) AS impression_user_bitmap,
    bitmap_union(ua.placement_show_user_bitmap) AS placement_show_user_bitmap
  FROM (
    SELECT
      CAST('${date_var}' AS date) AS dt,
      d.uid_key AS user_id,
      COALESCE(d.country_code, 'unknown') AS country_code,
      COALESCE(d.platform, 'other') AS platform,
      COALESCE(d.app_language, 'unknown') AS app_language,
      CASE
        WHEN NULLIF(TRIM(COALESCE(d.platform, '')), '') IS NOT NULL
         AND NULLIF(TRIM(COALESCE(d.os_version, '')), '') IS NOT NULL
        THEN CONCAT(TRIM(COALESCE(d.platform, '')), TRIM(COALESCE(d.os_version, '')))
        ELSE 'other'
      END AS app_version,
      COALESCE(d.channel, 'unknown') AS channel,
      CASE
        WHEN d.ref_dt IS NULL THEN 'unknown'
        WHEN DATEDIFF(CAST('${date_var}' AS date), d.ref_dt) = 0 THEN 'D0'
        WHEN DATEDIFF(CAST('${date_var}' AS date), d.ref_dt) BETWEEN 1 AND 7 THEN 'D1-D7'
        ELSE 'D8+'
      END AS user_type,
      COALESCE(d.short_play_code, 'unknown') AS short_play_code,
      COALESCE(d.campaign_id, 'unknown') AS campaign_id,
      COALESCE(d.optimizer_group_id, -1) AS optimizer_group_id,
      COALESCE(d.optimizer, 'unknown') AS optimizer,
      COALESCE(d.invest, 'unknown') AS invest,
      d.short_play_name,
      d.campaign_name,
      d.optimizer_group_name,
      d.is_active,
      f.ad_placement,
      COALESCE(f.ad_revenue, 0) AS ad_revenue,
      COALESCE(f.impression_cnt, 0) AS impression_cnt,
      COALESCE(f.placement_show_cnt, 0) AS placement_show_cnt,
      CASE
        WHEN COALESCE(f.impression_cnt, 0) > 0 THEN to_bitmap(d.uid_key)
        ELSE bitmap_empty()
      END AS impression_user_bitmap,
      CASE
        WHEN COALESCE(f.placement_show_cnt, 0) > 0 THEN to_bitmap(d.uid_key)
        ELSE bitmap_empty()
      END AS placement_show_user_bitmap,
      CASE
        WHEN f.ad_placement = 'app_open' THEN '开屏广告'
        WHEN f.ad_placement IN ('ads_unlock','daily_reward','check_in_double','continuous_ad_pop','continuous_ad_retention_pop','ads_retention_popup','unlock_choose_popup') THEN '激励广告'
        WHEN f.ad_placement IN ('exit_immersion_page','immersion_unlock_int','immersion_free_int') THEN '插页广告'
        WHEN f.ad_placement IN ('home_feed','list_feed','shorts_native') THEN '原生广告'
        WHEN f.ad_placement IS NULL THEN NULL
        ELSE '其他'
      END AS ad_scene_type
    FROM user_dim_active d
    LEFT JOIN ad_fact_by_placement f
      ON f.user_id = d.uid_key
      AND f.dt = CAST('${date_var}' AS date)
  ) ua
  GROUP BY GROUPING SETS (
    (
      ua.dt,
      ua.country_code,
      ua.platform,
      ua.app_language,
      ua.app_version,
      ua.channel,
      ua.user_type,
      ua.short_play_code,
      ua.campaign_id,
      ua.optimizer_group_id,
      ua.optimizer,
      ua.invest
    ),
    (
      ua.dt,
      ua.country_code,
      ua.platform,
      ua.app_language,
      ua.app_version,
      ua.channel,
      ua.user_type,
      ua.short_play_code,
      ua.campaign_id,
      ua.optimizer_group_id,
      ua.optimizer,
      ua.invest,
      ua.ad_scene_type,
      ua.ad_placement
    )
  )
)
-- grain_roll：f=14 维行，b=12 维行；允许无广告事实的 14 维行（placement/scene 为 NULL），COALESCE 后落表，
-- 使按日 bitmap_union_count(dau) 可覆盖全部 12 维切片，对齐 user_dim_active 活跃人数口径。
SELECT
  f.dt,
  md5(concat_ws('|',
    CAST(f.dt AS varchar),
    f.country_code,
    f.platform,
    f.app_language,
    f.app_version,
    f.channel,
    f.user_type,
    f.short_play_code,
    f.campaign_id,
    CAST(f.optimizer_group_id AS varchar),
    f.optimizer,
    f.invest,
    COALESCE(f.ad_scene_type, '无广告场景'),
    COALESCE(f.ad_placement, '无广告位')
  )) AS dim_hash,
  f.country_code,
  f.platform,
  f.app_language,
  f.app_version,
  f.channel,
  f.user_type,
  f.short_play_code,
  f.campaign_id,
  f.optimizer_group_id,
  f.optimizer,
  f.invest,
  COALESCE(f.ad_scene_type, '无广告场景') AS ad_scene_type,
  COALESCE(f.ad_placement, '无广告位') AS ad_placement,
  b.short_play_name,
  b.campaign_name,
  b.optimizer_group_name,
  b.dau,
  f.ad_revenue,
  f.impression_cnt,
  f.impression_uv,
  f.placement_show_cnt,
  f.placement_show_uv,
  f.impression_user_bitmap,
  f.placement_show_user_bitmap,
  NOW() AS etl_tm
FROM grain_roll f
INNER JOIN grain_roll b
  ON f.dt = b.dt
  AND f.country_code = b.country_code
  AND f.platform = b.platform
  AND f.app_language = b.app_language
  AND f.app_version = b.app_version
  AND f.channel = b.channel
  AND f.user_type = b.user_type
  AND f.short_play_code = b.short_play_code
  AND f.campaign_id = b.campaign_id
  AND f.optimizer_group_id = b.optimizer_group_id
  AND f.optimizer = b.optimizer
  AND f.invest = b.invest
WHERE f.g_place = 0
  AND f.g_scene = 0
  AND b.g_place = 1
  AND b.g_scene = 1;