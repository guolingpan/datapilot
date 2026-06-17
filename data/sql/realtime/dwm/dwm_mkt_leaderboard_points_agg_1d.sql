-- 营销积分：榜×日大盘（流水侧参与人数、积分、人机拆分）
-- 建表 DDL：建模分析/marketing_points_dwd_dwm_design.sql §3.2；INSERT 分区写法同 dwm_mkt_user_points_behavior_wide_1d.sql

insert overwrite dwm.dwm_mkt_leaderboard_points_agg_1d partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
SELECT
    dt,
    leaderboard_id,
    activity_id,
    MAX(lb_business_type_name) AS lb_business_type_name,
    COUNT(DISTINCT user_id) AS user_cnt,
    COUNT(DISTINCT CASE WHEN is_robot THEN user_id END) AS robot_user_cnt,
    COUNT(DISTINCT CASE WHEN NOT is_robot THEN user_id END) AS human_user_cnt,
    SUM(points_value) AS points_value_sum,
    COUNT(*) AS record_cnt
FROM dwd.dwd_bs_marketing_points_record_view
WHERE dt = DATE('${date_var}')
  AND leaderboard_id IS NOT NULL
GROUP BY dt, leaderboard_id, activity_id;
