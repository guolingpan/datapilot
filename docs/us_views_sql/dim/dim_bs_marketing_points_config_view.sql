CREATE VIEW `dim`.`dim_bs_marketing_points_config_view`
(
  `id` COMMENT "配置主键，与流水 points_config_id 关联",
  `create_time` COMMENT "创建时间(UTC+8)",
  `create_by` COMMENT "创建人",
  `update_time` COMMENT "更新时间(UTC+8)",
  `update_by` COMMENT "修改人",
  `marketing_link_id` COMMENT "自定义营销活动/落地页ID",
  `point_type` COMMENT "积分大类：0机器人加分 1用户活跃 2完成任务 3观看激励 4开通续费VIP 5内购充值",
  `sub_point_type` COMMENT "积分条件子类型(与ODS COMMENT一致)",
  `point_variable_int` COMMENT "积分参数转BIGINT，与流水 point_variable 对齐",
  `point_variable_raw` COMMENT "积分参数ODS原文字段",
  `config_points_value` COMMENT "规则配置的积分值",
  `upper_limit_switch` COMMENT "单日积分上限开关 0关 1开",
  `upper_limit_value` COMMENT "单日积分上限值",
  `point_type_name` COMMENT "积分大类中文释义",
  `sub_point_type_name` COMMENT "积分子类中文释义",
  `ml_link_title` COMMENT "营销链接标题(来自 dim_mg_marketing_link)",
  `ml_page_title` COMMENT "落地页标题",
  `ml_link_url` COMMENT "链接URL",
  `ml_language` COMMENT "语言",
  `ml_status` COMMENT "链接状态",
  `ml_share_main_title` COMMENT "分享主标题",
  `ml_share_sub_title` COMMENT "分享副标题",
  `ml_snow_id` COMMENT "营销链接 snow_id"
) AS
SELECT `ods`.`c`.`id`, hours_add(`ods`.`c`.`create_time`, 8) AS `create_time`, `ods`.`c`.`create_by`, hours_add(`ods`.`c`.`update_time`, 8) AS `update_time`, `ods`.`c`.`update_by`, `ods`.`c`.`marketing_link_id`, `ods`.`c`.`point_type`, `ods`.`c`.`sub_point_type`, CAST((trim(`ods`.`c`.`point_variable`)) AS BIGINT) AS `point_variable_int`, `ods`.`c`.`point_variable` AS `point_variable_raw`, `ods`.`c`.`points_value` AS `config_points_value`, `ods`.`c`.`upper_limit_switch`, `ods`.`c`.`upper_limit_value`, CASE `ods`.`c`.`point_type` WHEN 0 THEN '机器人加分' WHEN 1 THEN '用户活跃' WHEN 2 THEN '完成任务' WHEN 3 THEN '观看激励' WHEN 4 THEN '开通续费VIP' WHEN 5 THEN '内购充值' ELSE '其他' END AS `point_type_name`, CASE `ods`.`c`.`sub_point_type` WHEN 0 THEN '机器人固定加分' WHEN 1 THEN '机器人超出指定排名加分' WHEN 101 THEN '每日签到' WHEN 102 THEN '点赞收藏剧集' WHEN 201 THEN '完成新手任务' WHEN 202 THEN '完成全部每日任务' WHEN 301 THEN '观看指定短剧10集' WHEN 302 THEN '观看剧集数' WHEN 303 THEN '观看整部剧' WHEN 401 THEN '周卡' WHEN 402 THEN '月卡' WHEN 403 THEN '年卡' WHEN 501 THEN '内购商品按支付金额' ELSE (concat('未知_', CAST(`ods`.`c`.`sub_point_type` AS VARCHAR))) END AS `sub_point_type_name`, `dim`.`ml`.`link_title` AS `ml_link_title`, `dim`.`ml`.`page_title` AS `ml_page_title`, `dim`.`ml`.`link_url` AS `ml_link_url`, `dim`.`ml`.`language` AS `ml_language`, `dim`.`ml`.`status` AS `ml_status`, `dim`.`ml`.`share_main_title` AS `ml_share_main_title`, `dim`.`ml`.`share_sub_title` AS `ml_share_sub_title`, `dim`.`ml`.`snow_id` AS `ml_snow_id`
FROM `ods`.`ods_bs_marketing_points_config` AS `c` LEFT OUTER JOIN `dim`.`dim_mg_marketing_link_view` AS `ml` ON `ods`.`c`.`marketing_link_id` = `dim`.`ml`.`id`
WHERE (ifnull(`ods`.`c`.`del_flag`, 0)) = 0;
