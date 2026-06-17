-- 营销积分：用户×日×积分类型汇总（来源 dwd_bs_marketing_points_record_view）
-- 建表 DDL：建模分析/marketing_points_dwd_dwm_design.sql §3.1；INSERT 分区写法同 dwm_mkt_user_points_behavior_wide_1d.sql

insert overwrite dwm.dwm_mkt_user_points_agg_1d partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
SELECT
    dt,
    user_id,
    leaderboard_id,
    activity_id,
    point_type,
    sub_point_type,
    CAST(is_robot AS TINYINT) AS is_robot,
    SUM(points_value) AS points_value_sum,
    COUNT(*) AS record_cnt,
    MIN(create_time) AS first_record_time,
    MAX(create_time) AS last_record_time
FROM dwd.dwd_bs_marketing_points_record_view
WHERE dt = DATE('${date_var}')
GROUP BY
    dt,
    user_id,
    leaderboard_id,
    activity_id,
    point_type,
    sub_point_type,
    is_robot;
