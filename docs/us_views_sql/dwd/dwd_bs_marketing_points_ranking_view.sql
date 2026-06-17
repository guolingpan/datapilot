CREATE VIEW `dwd`.`dwd_bs_marketing_points_ranking_view`
(
  `dt` COMMENT "业务日 date(create_time UTC+8)",
  `id` COMMENT "快照行主键",
  `create_time` COMMENT "创建时间(UTC+8)",
  `create_by` COMMENT "创建人",
  `update_time` COMMENT "更新时间(UTC+8)",
  `update_by` COMMENT "修改人",
  `leaderboard_id` COMMENT "统一排行榜ID",
  `user_id` COMMENT "用户ID",
  `nick_name` COMMENT "用户昵称(冗余)",
  `head_picture_url` COMMENT "用户头像(冗余)",
  `user_type` COMMENT "是否机器人 0否 1是",
  `is_robot` COMMENT "是否机器人(便于过滤)",
  `total_points` COMMENT "榜内累计总积分",
  `first_top200` COMMENT "首次进入200名 0否 1是",
  `first_top3` COMMENT "首次进入前3名 0否 1是",
  `first_max_display_rank` COMMENT "首次进入最大显示榜单数 0否 1是",
  `first_min_display_rank` COMMENT "首次进入最小显示榜单数 0否 1是",
  `is_show` COMMENT "是否在榜展示 0否 1是",
  `lb_leaderboard_name` COMMENT "榜维-榜名称",
  `lb_business_type_name` COMMENT "榜维-业务类型中文名",
  `lb_points_start_time` COMMENT "榜维-积分统计开始(UTC+8)",
  `lb_points_end_time` COMMENT "榜维-积分统计结束(UTC+8)"
) AS
SELECT date(hours_add(`ods`.`s`.`create_time`, 8)) AS `dt`, `ods`.`s`.`id`, hours_add(`ods`.`s`.`create_time`, 8) AS `create_time`, `ods`.`s`.`create_by`, hours_add(`ods`.`s`.`update_time`, 8) AS `update_time`, `ods`.`s`.`update_by`, `ods`.`s`.`leaderboard_id`, `ods`.`s`.`user_id`, `ods`.`s`.`nick_name`, `ods`.`s`.`head_picture_url`, `ods`.`s`.`user_type`, (ifnull(`ods`.`s`.`user_type`, 0)) = 1 AS `is_robot`, `ods`.`s`.`total_points`, `ods`.`s`.`first_top200`, `ods`.`s`.`first_top3`, `ods`.`s`.`first_max_display_rank`, `ods`.`s`.`first_min_display_rank`, `ods`.`s`.`is_show`, `dim`.`lb`.`leaderboard_name` AS `lb_leaderboard_name`, `dim`.`lb`.`business_type_name` AS `lb_business_type_name`, `dim`.`lb`.`points_start_time` AS `lb_points_start_time`, `dim`.`lb`.`points_end_time` AS `lb_points_end_time`
FROM `ods`.`ods_bs_marketing_points_ranking` AS `s` LEFT OUTER JOIN `dim`.`dim_mg_points_ranking_view` AS `lb` ON `ods`.`s`.`leaderboard_id` = `dim`.`lb`.`leaderboard_id`
WHERE (ifnull(`ods`.`s`.`del_flag`, 0)) = 0;
