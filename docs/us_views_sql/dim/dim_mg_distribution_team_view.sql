CREATE VIEW `dim`.`dim_mg_distribution_team_view`
(
  `id`,
  `team_id`,
  `name`,
  `alias`,
  `contact`,
  `phone`,
  `email`,
  `return_cycle`,
  `ip_white_list`,
  `notice_url`,
  `remark`,
  `secret_key`,
  `team_status`,
  `create_by`,
  `update_by`,
  `create_time`,
  `update_time`,
  `del_flag`
) AS
SELECT `ods`.`ods_mg_distribution_team`.`id`, `ods`.`ods_mg_distribution_team`.`team_id`, `ods`.`ods_mg_distribution_team`.`name`, `ods`.`ods_mg_distribution_team`.`alias`, `ods`.`ods_mg_distribution_team`.`contact`, `ods`.`ods_mg_distribution_team`.`phone`, `ods`.`ods_mg_distribution_team`.`email`, `ods`.`ods_mg_distribution_team`.`return_cycle`, `ods`.`ods_mg_distribution_team`.`ip_white_list`, `ods`.`ods_mg_distribution_team`.`notice_url`, `ods`.`ods_mg_distribution_team`.`remark`, `ods`.`ods_mg_distribution_team`.`secret_key`, `ods`.`ods_mg_distribution_team`.`team_status`, `ods`.`ods_mg_distribution_team`.`create_by`, `ods`.`ods_mg_distribution_team`.`update_by`, hours_add(`ods`.`ods_mg_distribution_team`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_distribution_team`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_distribution_team`.`del_flag`
FROM `ods`.`ods_mg_distribution_team`
WHERE `ods`.`ods_mg_distribution_team`.`del_flag` = 0;
