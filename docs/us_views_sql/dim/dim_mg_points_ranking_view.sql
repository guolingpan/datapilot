CREATE VIEW `dim`.`dim_mg_points_ranking_view`
(
  `leaderboard_id` COMMENT "统一榜主键，与流水/快照 leaderboard_id 关联",
  `leaderboard_name` COMMENT "活动/榜名称(event_name)",
  `identifier` COMMENT "营销活动标识符",
  `location_x` COMMENT "展示位置x(仅营销活动榜)",
  `location_y` COMMENT "展示位置y(仅营销活动榜)",
  `points_start_time` COMMENT "积分统计开始时间(UTC+8)",
  `points_end_time` COMMENT "积分统计结束时间(UTC+8)",
  `default_show_rank_cnt` COMMENT "默认展示榜单人数",
  `max_show_rank_cnt` COMMENT "最大展示榜单人数",
  `prize_rankings` COMMENT "有奖名次(前X名有奖)",
  `business_type` COMMENT "业务类型 1营销活动 2全球榜",
  `business_type_name` COMMENT "业务类型中文名",
  `extended` COMMENT "扩展字段(JSON/文本，ODS原样)",
  `create_time` COMMENT "创建时间(UTC+8)",
  `update_time` COMMENT "更新时间(UTC+8)",
  `create_by` COMMENT "创建人",
  `update_by` COMMENT "修改人"
) AS
SELECT `ods`.`r`.`id` AS `leaderboard_id`, `ods`.`r`.`event_name` AS `leaderboard_name`, `ods`.`r`.`identifier`, `ods`.`r`.`location_x`, `ods`.`r`.`location_y`, hours_add(`ods`.`r`.`points_start_date`, 8) AS `points_start_time`, hours_add(`ods`.`r`.`points_end_date`, 8) AS `points_end_time`, `ods`.`r`.`default_show_rank_cnt`, `ods`.`r`.`max_show_rank_cnt`, `ods`.`r`.`prize_rankings`, `ods`.`r`.`business_type`, CASE `ods`.`r`.`business_type` WHEN 1 THEN '营销活动' WHEN 2 THEN '全球榜' ELSE '其他' END AS `business_type_name`, `ods`.`r`.`extended`, hours_add(`ods`.`r`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`r`.`update_time`, 8) AS `update_time`, `ods`.`r`.`create_by`, `ods`.`r`.`update_by`
FROM `ods`.`ods_mg_points_ranking` AS `r`
WHERE (ifnull(`ods`.`r`.`del_flag`, 0)) = 0;
