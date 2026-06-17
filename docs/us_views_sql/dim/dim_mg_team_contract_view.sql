CREATE VIEW `dim`.`dim_mg_team_contract_view`
(
  `id`,
  `mode`,
  `team_id`,
  `rebate_type`,
  `rebate_value`,
  `start_time`,
  `end_time`,
  `android_channel_fee`,
  `ios_channel_fee`,
  `create_by`,
  `update_by`,
  `create_time`,
  `update_time`,
  `del_flag`
) AS
SELECT `ods`.`ods_mg_team_contract`.`id`, `ods`.`ods_mg_team_contract`.`mode`, `ods`.`ods_mg_team_contract`.`team_id`, `ods`.`ods_mg_team_contract`.`rebate_type`, `ods`.`ods_mg_team_contract`.`rebate_value`, hours_add(`ods`.`ods_mg_team_contract`.`start_time`, 8) AS `start_time`, hours_add(`ods`.`ods_mg_team_contract`.`end_time`, 8) AS `end_time`, `ods`.`ods_mg_team_contract`.`android_channel_fee`, `ods`.`ods_mg_team_contract`.`ios_channel_fee`, `ods`.`ods_mg_team_contract`.`create_by`, `ods`.`ods_mg_team_contract`.`update_by`, hours_add(`ods`.`ods_mg_team_contract`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_team_contract`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_team_contract`.`del_flag`
FROM `ods`.`ods_mg_team_contract`
WHERE `ods`.`ods_mg_team_contract`.`del_flag` = 0;
