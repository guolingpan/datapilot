-- 营销积分：榜×用户×日快照（按「当日有更新」的版本：date(update_time)=分区日，同日多版本取 update_time 最新）
-- 口径 B：与计划文档一致；若需按 create_time 分区请改 WHERE 条件
-- 建表 DDL：建模分析/marketing_points_dwd_dwm_design.sql §3.3；INSERT 分区写法同 dwm_mkt_user_points_behavior_wide_1d.sql

insert overwrite dwm.dwm_mkt_leaderboard_user_snapshot_1d partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
SELECT
    DATE('${date_var}') AS dt,
    leaderboard_id,
    user_id,
    CAST(is_robot AS TINYINT) AS is_robot,
    total_points,
    is_show,
    first_top200,
    first_top3,
    snapshot_update_time
FROM (
    SELECT
        leaderboard_id,
        user_id,
        is_robot,
        total_points,
        is_show,
        first_top200,
        first_top3,
        update_time AS snapshot_update_time,
        ROW_NUMBER() OVER (
            PARTITION BY leaderboard_id, user_id
            ORDER BY update_time DESC, id DESC
        ) AS rk
    FROM dwd.dwd_bs_marketing_points_ranking_view
    WHERE DATE(update_time) = DATE('${date_var}')
) t
WHERE rk = 1;
