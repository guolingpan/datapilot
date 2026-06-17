/**
CREATE TABLE ads.ads_bi_ad_new_user_metrics_report_1d(
   `md5_key`  string COMMENT 'md5_key',
    country_code STRING COMMENT '国家代码',
    platform STRING COMMENT '设备类型',
    first_campaign_id STRING COMMENT '当天首次归因系列 ID',
    max_streak_days STRING COMMENT '目标用户最大连续登录天数',
    new_user_cnt INT COMMENT '新用户数量',
    retention_2d INT COMMENT '连续 2 天留存人数',
    retention_3d INT COMMENT '连续 3 天留存人数',
    retention_7d INT COMMENT '连续 7 天留存人数',
    retention_15d INT COMMENT '连续 15 天留存人数',
    retention_30d INT COMMENT '连续 30 天留存人数',
    ltv1 DECIMAL(20,6) COMMENT '注册后 1 天内的平均 LTV',
    ltv2 DECIMAL(20,6),
    ltv3 DECIMAL(20,6),
    ltv4 DECIMAL(20,6),
    ltv5 DECIMAL(20,6),
    ltv6 DECIMAL(20,6),
    ltv7 DECIMAL(20,6),
    ltv8 DECIMAL(20,6),
    ltv9 DECIMAL(20,6),
    ltv10 DECIMAL(20,6),
    ltv11 DECIMAL(20,6),
    ltv12 DECIMAL(20,6),
    ltv13 DECIMAL(20,6),
    ltv14 DECIMAL(20,6),
    ltv15 DECIMAL(20,6),
    ltv16 DECIMAL(20,6),
    ltv17 DECIMAL(20,6),
    ltv18 DECIMAL(20,6),
    ltv19 DECIMAL(20,6),
    ltv20 DECIMAL(20,6),
    ltv21 DECIMAL(20,6),
    ltv22 DECIMAL(20,6),
    ltv23 DECIMAL(20,6),
    ltv24 DECIMAL(20,6),
    ltv25 DECIMAL(20,6),
    ltv26 DECIMAL(20,6),
    ltv27 DECIMAL(20,6),
    ltv28 DECIMAL(20,6),
    ltv29 DECIMAL(20,6),
    ltv30 DECIMAL(20,6),
    valid_play_short_code INT COMMENT '有效播放剧数',
    valid_play_short_code_episode INT COMMENT '有效播放剧集数',
    top_short_code STRING COMMENT '有效播放人数最多的剧 code',
    top_short_code_user_count INT COMMENT '剧 code 对应的有效播放人数',
    etl_tm string COMMENT 'ETL 清洗时间'
)
COMMENT '30天内新用户指标分析'
PARTITIONED BY (
  `dt` string COMMENT '事件时间' );
*/

-- 获取每个用户的首次出现日期和首次归因信息
WITH user_first_attribution AS (
    SELECT
        user_key,
        first_dt,
        first_country_code,
        first_platform,
        first_campaign_id
    FROM (
        SELECT
            COALESCE(user_id, match_id) AS user_key,
            dt AS first_dt,
            country_code AS first_country_code,
            platform AS first_platform,
            campaign_id AS first_campaign_id,
            ROW_NUMBER() OVER (PARTITION BY COALESCE(user_id, match_id) ORDER BY dt) AS rn
        FROM ads.ads_wide_user_create_v3_1d
        WHERE dt BETWEEN DATE_ADD('${date_var}', -30) AND '${date_var}'
    ) t
    WHERE rn = 1
),
-- 新增用户并标记是否为重新归因
new_user_info_tmp AS (
    SELECT
        t.dt,
        COALESCE(t.user_id, t.match_id) AS user_id,
        COALESCE(t1.first_country_code, t.country_code) AS country_code,
        COALESCE(t1.first_platform, t.platform) AS platform,
        COALESCE(t1.first_campaign_id, t.campaign_id) AS first_campaign_id,
        CASE WHEN t.dt > t1.first_dt OR t.campaign_id != t1.first_campaign_id THEN 1 ELSE 0 END AS is_reattributed
    FROM ads.ads_wide_user_create_v3_1d t
    LEFT JOIN user_first_attribution t1
        ON COALESCE(t.user_id, t.match_id) = t1.user_key
    WHERE t.dt BETWEEN DATE_ADD('${date_var}', -30) AND '${date_var}'
),
-- 用户收入汇总（覆盖用户创建后30天）
user_all_pay_amt_tmp AS (
    SELECT
        user_id,
        dt,
        SUM(pay_amt) AS daily_pay_amt
    FROM (
        -- 1. 订单支付金额
        SELECT 
            t.user_id,
            t.dt,
            SUM(t1.pay_amt) AS pay_amt
        FROM new_user_info_tmp t
        INNER JOIN dwm.dwm_trade_user_order_1d t1
            ON t.user_id = t1.user_id
            AND t1.dt BETWEEN date_add(t.dt, 1) AND date_add(t.dt, 30)
            AND t1.order_status IN (2, 5)
        GROUP BY t.user_id, t.dt
        UNION ALL
        -- 2. 订阅支付金额
        SELECT 
            t.user_id,
            t.dt,
            SUM(t1.pay_amt) AS pay_amt
        FROM new_user_info_tmp t
        INNER JOIN dwm.dwm_trade_user_order_1d t1
            ON t.user_id = t1.user_id
            AND t1.dt BETWEEN date_add(t.dt, 1) AND date_add(t.dt, 30)
          AND t1.status IN (1, 5)
        GROUP BY t.user_id, t.dt
        UNION ALL
        -- 3. 广告收入
        SELECT 
            t.user_id,
            t.dt,
            SUM(t1.ecpm) AS pay_amt
        FROM new_user_info_tmp t
        INNER JOIN dwm.dwm_trade_user_order_1d t1
            ON t.user_id = t1.user_id
            AND t1.dt BETWEEN date_add(t.dt, 1) AND date_add(t.dt, 30)
        GROUP BY t.user_id, t.dt
    ) revenue_sources
    GROUP BY user_id, dt
),
-- 计算用户新增后1天到30天内的累计收入
user_ltv_calculation AS (
    SELECT
        t.dt,
        t.user_id,
        t.country_code,
        t.platform,
        t.first_campaign_id,
        t.is_reattributed,
        -- 计算新增后第1天到第30天的收入
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 1) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d1,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 2) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d2,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 3) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d3,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 4) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d4,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 5) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d5,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 6) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d6,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 7) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d7,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 8) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d8,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 9) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d9,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 10) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d10,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 11) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d11,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 12) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d12,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 13) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d13,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 14) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d14,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 15) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d15,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 16) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d16,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 17) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d17,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 18) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d18,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 19) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d19,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 20) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d20,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 21) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d21,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 22) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d22,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 23) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d23,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 24) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d24,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 25) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d25,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 26) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d26,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 27) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d27,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 28) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d28,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 29) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d29,
        SUM(CASE WHEN t1.dt = DATE_ADD(t.dt, 30) THEN t1.daily_pay_amt ELSE 0 END) AS revenue_d30
    FROM new_user_info_tmp t
    LEFT JOIN user_all_pay_amt_tmp t1
        ON t.user_id = t1.user_id
        AND t1.dt BETWEEN DATE_ADD(t.dt, 1) AND DATE_ADD(t.dt, 30)
    GROUP BY 
        t.dt, t.user_id, t.country_code, t.platform, t.first_campaign_id, t.is_reattributed
),
-- LTV指标计算
ltv_metrics AS (
    SELECT
        dt,
        country_code,
        platform,
        first_campaign_id,
        -- 原始归因用户的LTV
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d1 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv1,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d2 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv2,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d3 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv3,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d4 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv4,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d5 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv5,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d6 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv6,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d7 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv7,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d8 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv8,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d9 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv9,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d10 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv10,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d11 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv11,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d12 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv12,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d13 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv13,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d14 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv14,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d15 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv15,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d16 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv16,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d17 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv17,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d18 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv18,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d19 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv19,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d20 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv20,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d21 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv21,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d22 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv22,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d23 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv23,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d24 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv24,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d25 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv25,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d26 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv26,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d27 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv27,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d28 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv28,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d29 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv29,
        SUM(CASE WHEN is_reattributed = 0 THEN revenue_d30 ELSE 0 END) / NULLIF(COUNT(DISTINCT CASE WHEN is_reattributed = 0 THEN user_id END), 0) AS ltv30
    FROM user_ltv_calculation
    GROUP BY dt, country_code, platform, first_campaign_id
),
-- 用户连续登录天数
user_streaks_base_tmp AS (
    SELECT
        user_id,
        MAX(streak_days) AS user_max_streak
    FROM (
        SELECT
            user_id,
            dt,
            streak_group,
            COUNT(*) AS streak_days  -- 同组内的记录数即连续登录天数
        FROM (
            SELECT
                user_id,
                dt,
                DATE_SUB(dt, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY dt)) AS streak_group
            FROM dwm.dwm_user_wide_active_1d
            WHERE event_name IN ('app_start', 'app_launch', 'interactive')
              AND user_id IN (SELECT user_id FROM new_user_info_tmp)
              AND dt BETWEEN DATE_ADD('${date_var}', -30) AND '${date_var}'
        ) t_group
        GROUP BY user_id, dt, streak_group
    ) t_user_streak
    GROUP BY user_id
),
user_streaks_tmp AS (
    SELECT
        t.dt,
        t.country_code,
        t.platform,
        t.first_campaign_id,
        t1.user_max_streak  
    FROM new_user_info_tmp t
    INNER JOIN user_streaks_base_tmp t1
        ON t.user_id = t1.user_id
    GROUP BY
        t.dt,
        t.country_code,
        t.platform,
        t.first_campaign_id,
        t1.user_max_streak
),
-- 留存计算
user_retention_tmp AS (
    SELECT
        t.dt,
        t.country_code,
        t.platform,
        t.first_campaign_id,
        COUNT(DISTINCT t.user_id) AS new_user_cnt,
        COUNT(DISTINCT CASE WHEN t1.dt = DATE_ADD(t.dt, 1) THEN t1.user_id END) AS retention_2d,
        COUNT(DISTINCT CASE WHEN t1.dt = DATE_ADD(t.dt, 2) THEN t1.user_id END) AS retention_3d,
        COUNT(DISTINCT CASE WHEN t1.dt = DATE_ADD(t.dt, 6) THEN t1.user_id END) AS retention_7d,
        COUNT(DISTINCT CASE WHEN t1.dt = DATE_ADD(t.dt, 14) THEN t1.user_id END) AS retention_15d,
        COUNT(DISTINCT CASE WHEN t1.dt = DATE_ADD(t.dt, 29) THEN t1.user_id END) AS retention_30d
    FROM new_user_info_tmp t
    LEFT JOIN (
        SELECT t1.dt, t1.user_id
        FROM new_user_info_tmp t
        LEFT JOIN dwm.dwm_user_wide_active_1d t1
            ON t.user_id = t1.user_id
            AND t1.dt BETWEEN DATE_ADD(t.dt, 1) AND DATE_ADD(t.dt, 30)
        WHERE t1.event_name IN ('app_start','app_launch','interactive')
        GROUP BY t1.dt, t1.user_id
    ) t1
        ON t.user_id = t1.user_id
        AND t1.dt BETWEEN DATE_ADD(t.dt, 1) AND DATE_ADD(t.dt, 30)
    GROUP BY t.dt, t.country_code, t.platform, t.first_campaign_id
),
-- 用户7天内的有效观剧行为
base_data AS (
    SELECT
        t1.dt,
        t1.user_id,
        t1.short_play_code,
        t1.episode,
        t1.eff_watch_cnt,
        t.country_code,
        t.platform,
        t.first_campaign_id
    FROM new_user_info_tmp t
    LEFT JOIN dwm.dwm_watch_user_play_time_real_1d t1
        ON t.user_id = t1.user_id
        AND t1.dt BETWEEN t.dt AND DATE_ADD(t.dt, 6)
        AND t1.eff_watch_cnt > 0
),
-- 剧统计有效播放人数（用户数）
agg_play AS (
    SELECT
        dt,
        country_code,
        platform,
        first_campaign_id,
        short_play_code,
        COUNT(DISTINCT user_id) AS play_user_cnt
    FROM base_data
    GROUP BY dt, country_code, platform, first_campaign_id, short_play_code
),
-- 对每个分组内的剧按播放人数排名
rank_play AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY dt, country_code, platform, first_campaign_id 
            ORDER BY play_user_cnt DESC
        ) AS rn
    FROM agg_play
),
-- 观剧汇总
seven_play_short_tmp AS (
    SELECT
        t.dt,
        t.country_code,
        t.platform,
        t.first_campaign_id,
        COUNT(DISTINCT p.short_play_code) AS valid_play_short_code,  -- 有效播放剧数
        COUNT(DISTINCT CONCAT(p.short_play_code, '_', p.episode)) AS valid_play_short_code_episode,  -- 有效播放剧集数
        MAX(CASE WHEN rp.rn = 1 THEN rp.short_play_code END) AS top_short_code,  -- 播放人数最多的剧
        MAX(CASE WHEN rp.rn = 1 THEN rp.play_user_cnt END) AS top_short_code_play_count  -- 对应播放人数
    FROM new_user_info_tmp t
    LEFT JOIN base_data p
        ON t.user_id = p.user_id
        AND p.dt BETWEEN t.dt AND DATE_ADD(t.dt, 6)
    LEFT JOIN rank_play rp
        ON p.dt = rp.dt
        AND p.country_code = rp.country_code
        AND p.platform = rp.platform
        AND p.first_campaign_id = rp.first_campaign_id
        AND p.short_play_code = rp.short_play_code
    GROUP BY t.dt, t.country_code, t.platform, t.first_campaign_id
)


INSERT OVERWRITE ads.ads_bi_ad_new_user_metrics_report_1d PARTITION(dt)
SELECT
    MD5(UUID()) AS md5_key,
    t.country_code,
    t.platform,
    t.first_campaign_id,
    t3.user_max_streak,  
    t.new_user_cnt,
    t.retention_2d,
    t.retention_3d,
    t.retention_7d,
    t.retention_15d,
    t.retention_30d,
    t1.ltv1, t1.ltv2, t1.ltv3, t1.ltv4, t1.ltv5, t1.ltv6, t1.ltv7, t1.ltv8, t1.ltv9, t1.ltv10,
    t1.ltv11, t1.ltv12, t1.ltv13, t1.ltv14, t1.ltv15, t1.ltv16, t1.ltv17, t1.ltv18, t1.ltv19, t1.ltv20,
    t1.ltv21, t1.ltv22, t1.ltv23, t1.ltv24, t1.ltv25, t1.ltv26, t1.ltv27, t1.ltv28, t1.ltv29, t1.ltv30,
    t2.valid_play_short_code,
    t2.valid_play_short_code_episode,
    t2.top_short_code,
    t2.top_short_code_play_count,
    CURRENT_TIMESTAMP() AS etl_tm,
    t.dt
FROM user_retention_tmp t
LEFT JOIN ltv_metrics t1
    ON t.dt = t1.dt
    AND t.country_code = t1.country_code
    AND t.platform = t1.platform
    AND t.first_campaign_id = t1.first_campaign_id
LEFT JOIN seven_play_short_tmp t2
    ON t.dt = t2.dt
    AND t.country_code = t2.country_code
    AND t.platform = t2.platform
    AND t.first_campaign_id = t2.first_campaign_id
LEFT JOIN user_streaks_tmp t3
    ON t.dt = t3.dt
    AND t.country_code = t3.country_code
    AND t.platform = t3.platform
    AND t.first_campaign_id = t3.first_campaign_id
GROUP BY
    MD5(UUID()),
    t.country_code,
    t.platform,
    t.first_campaign_id,
    t3.user_max_streak,  
    t.new_user_cnt,
    t.retention_2d,
    t.retention_3d,
    t.retention_7d,
    t.retention_15d,
    t.retention_30d,
    t1.ltv1, t1.ltv2, t1.ltv3, t1.ltv4, t1.ltv5, t1.ltv6, t1.ltv7, t1.ltv8, t1.ltv9, t1.ltv10,
    t1.ltv11, t1.ltv12, t1.ltv13, t1.ltv14, t1.ltv15, t1.ltv16, t1.ltv17, t1.ltv18, t1.ltv19, t1.ltv20,
    t1.ltv21, t1.ltv22, t1.ltv23, t1.ltv24, t1.ltv25, t1.ltv26, t1.ltv27, t1.ltv28, t1.ltv29, t1.ltv30,
    t2.valid_play_short_code,
    t2.valid_play_short_code_episode,
    t2.top_short_code,
    t2.top_short_code_play_count,
    t.dt