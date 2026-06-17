CREATE VIEW `dim`.`dim_bs_promotion_view`
(
  `id`,
  `team_id`,
  `campaign_id`,
  `campaign_name`,
  `link_url`,
  `short_play_code`,
  `create_time`
) AS
SELECT `ods`.`ods_bs_promotion`.`id`, `ods`.`ods_bs_promotion`.`team_id`, `ods`.`ods_bs_promotion`.`campaign_id`, `ods`.`ods_bs_promotion`.`campaign_name`, `ods`.`ods_bs_promotion`.`link_url`, `ods`.`ods_bs_promotion`.`short_play_code`, hours_add(`ods`.`ods_bs_promotion`.`create_time`, 8) AS `create_time`
FROM `ods`.`ods_bs_promotion`;
