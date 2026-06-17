-- 营销积分：配置×日命中（任务热度）
-- 建表 DDL：建模分析/marketing_points_dwd_dwm_design.sql §3.4；INSERT 分区写法同 dwm_mkt_user_points_behavior_wide_1d.sql

insert overwrite dwm.dwm_mkt_points_config_hit_1d partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
SELECT
    dt,
    points_config_id,
    COUNT(*) AS hit_cnt,
    SUM(points_value) AS points_value_sum
FROM dwd.dwd_bs_marketing_points_record_view
WHERE dt = DATE('${date_var}')
  AND points_config_id IS NOT NULL
GROUP BY dt, points_config_id;
