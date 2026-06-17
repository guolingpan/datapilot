-- 营销积分：用户×活动×榜 行为宽表（对齐 建模分析/验证sql.sql）
-- 建表 DDL：建模分析/marketing_points_dwd_dwm_design.sql §3.5（须为 PARTITION BY date_trunc('day', dt)，与同仓 dwm_flow/dwm_market 一致）
-- 口径：榜时间窗内流水，且 date(update_time) ≤ 分区日（累计至该自然日）；今日/昨日相对分区日
-- 调度占位：${date_var} = yyyy-MM-dd
--
-- 若 insert overwrite ... partition(dt='${date_var}') 仍报「No partition specified in partition lists」：
--   1) 执行 SHOW CREATE TABLE dwm.dwm_mkt_user_points_behavior_wide_1d；
--      若仍是 PARTITION BY RANGE(dt) 或带 dynamic_partition.* 的旧 DDL，则 partition(dt='...') 在本 FE 往往无效，
--      须 DROP 后按设计稿 §3.5 重建为 date_trunc 分区表，再跑本语句。
--   2) 在重建前临时灌数：SHOW PARTITIONS FROM 本表，用物理名写入，例如：
--      insert overwrite dwm.dwm_mkt_user_points_behavior_wide_1d partition(p20260326) SELECT ...
--      （p+yyyymmdd 以 PartitionName 为准。）
--   3) 部分 3.4+ 集群可尝试不写 PARTITION，开启动态覆盖（以官方版本说明为准）：
--      INSERT /*+set_var(dynamic_overwrite=true)*/ OVERWRITE dwm.dwm_mkt_user_points_behavior_wide_1d SELECT ... ;

insert overwrite dwm.dwm_mkt_user_points_behavior_wide_1d partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
SELECT
    DATE('${date_var}') AS dt,
    r.user_id,
    r.leaderboard_id,
    r.activity_id,
    CASE r.user_platform
        WHEN 1 THEN 'android'
        WHEN 2 THEN 'ios'
        ELSE NULL
    END AS platform_str,
    CASE WHEN r.is_robot THEN '机器人' ELSE '非机器人' END AS user_type_name,
    r.nick_name,
    r.user_country_code AS country_code,
    r.act_ml_link_title AS link_title,
    r.act_ml_page_title AS page_title,
    r.lb_business_type_name AS business_type_name,
    r.lb_points_start_time AS activity_start_time,
    r.lb_points_end_time AS activity_end_time,
    SUM(IF(r.sub_point_type = 101, 1, 0)) AS sign_cnt,
    SUM(IF(r.sub_point_type = 102, 1, 0)) AS click_fav_cnt,
    SUM(IF(r.sub_point_type = 201, 1, 0)) AS newbie_task_cnt,
    SUM(IF(r.sub_point_type = 202, 1, 0)) AS daily_task_cnt,
    SUM(IF(r.sub_point_type = 302, 1, 0)) AS watch_episode_cnt,
    SUM(IF(r.sub_point_type = 303, 1, 0)) AS watch_drama_cnt,
    CASE
        WHEN SUM(IF(CAST(r.point_variable AS VARCHAR) = '40101', 1, 0)) > 0 THEN '是'
        ELSE '否'
    END AS is_vip_renew,
    SUM(
        IF(
            CAST(r.point_variable AS VARCHAR) = '40102',
            COALESCE(r.sub_real_dollar, 0.0),
            0.0
        )
    ) AS vip_pay_amount,
    CASE
        WHEN SUM(IF(CAST(r.point_variable AS VARCHAR) = '50101', 1, 0)) > 0 THEN '是'
        ELSE '否'
    END AS is_iap_buy,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '50102', 1, 0)) AS iap_9_99_cnt,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '50103', 1, 0)) AS iap_49_99_cnt,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '50104', 1, 0)) AS iap_99_99_cnt,
    SUM(IF(r.sub_point_type = 101, r.points_value, 0)) AS sign_points,
    SUM(IF(r.sub_point_type = 102, r.points_value, 0)) AS click_fav_points,
    SUM(IF(r.sub_point_type = 201, r.points_value, 0)) AS newbie_task_points,
    SUM(IF(r.sub_point_type = 202, r.points_value, 0)) AS daily_task_points,
    SUM(IF(r.sub_point_type = 302, r.points_value, 0)) AS watch_episode_points,
    SUM(IF(r.sub_point_type = 303, r.points_value, 0)) AS watch_drama_points,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '40101', r.points_value, 0)) AS vip_open_points,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '40102', r.points_value, 0)) AS vip_pay_points,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '50101', r.points_value, 0)) AS iap_buy_points,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '50102', r.points_value, 0)) AS iap_9_99_points,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '50103', r.points_value, 0)) AS iap_49_99_points,
    SUM(IF(CAST(r.point_variable AS VARCHAR) = '50104', r.points_value, 0)) AS iap_99_99_points,
    SUM(
        IF(
            r.point_type IN (1, 2, 3, 4, 5)
            AND DATE(r.update_time) = DATE('${date_var}'),
            r.points_value,
            0
        )
    ) AS today_total_points,
    SUM(
        IF(
            r.point_type IN (1, 2, 3, 4, 5)
            AND DATE(r.update_time) = DATE(date_sub('${date_var}', INTERVAL 1 DAY)),
            r.points_value,
            0
        )
    ) AS yesterday_total_points,
    SUM(IF(r.point_type IN (1, 2, 3, 4, 5), r.points_value, 0)) AS total_points,
    CASE
        WHEN IFNULL(MAX(sf.is_show_user), 0) = 0 THEN '未进入活动用户'
        ELSE '进入活动用户'
    END AS is_in_activity,
    IFNULL(MAX(sf.is_show_user), 0) AS is_show_user,
    NOW() AS etl_tm
FROM dwd.dwd_bs_marketing_points_record_view r
LEFT JOIN (
    SELECT
        user_id,
        leaderboard_id,
        MAX(is_show) AS is_show_user
    FROM dwd.dwd_bs_marketing_points_ranking_view
    GROUP BY user_id, leaderboard_id
) sf ON r.user_id = sf.user_id AND r.leaderboard_id = sf.leaderboard_id
WHERE
    r.lb_points_start_time IS NOT NULL
    AND r.lb_points_end_time IS NOT NULL
    AND r.update_time >= r.lb_points_start_time
    AND r.update_time <= r.lb_points_end_time
    AND DATE(r.update_time) <= DATE('${date_var}')
GROUP BY
    r.user_id,
    r.leaderboard_id,
    r.activity_id,
    CASE r.user_platform
        WHEN 1 THEN 'android'
        WHEN 2 THEN 'ios'
        ELSE NULL
    END,
    CASE WHEN r.is_robot THEN '机器人' ELSE '非机器人' END,
    r.nick_name,
    r.user_country_code,
    r.act_ml_link_title,
    r.act_ml_page_title,
    r.lb_business_type_name,
    r.lb_points_start_time,
    r.lb_points_end_time;
