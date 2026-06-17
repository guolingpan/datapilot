CREATE VIEW `dim`.`dim_mg_short_link_url_view`
(
  `id`,
  `link_remark`,
  `short_link_url`,
  `long_link_url`,
  `click_num`,
  `link_type`,
  `link_id`,
  `link_name`,
  `create_by`,
  `creator_id`,
  `create_time`,
  `update_by`,
  `update_time`,
  `del_flag`,
  `campaign_id`
) AS
SELECT `ods`.`ods_mg_short_link_url`.`id`, `ods`.`ods_mg_short_link_url`.`link_remark`, `ods`.`ods_mg_short_link_url`.`short_link_url`, `ods`.`ods_mg_short_link_url`.`long_link_url`, `ods`.`ods_mg_short_link_url`.`click_num`, `ods`.`ods_mg_short_link_url`.`link_type`, `ods`.`ods_mg_short_link_url`.`link_id`, `ods`.`ods_mg_short_link_url`.`link_name`, `ods`.`ods_mg_short_link_url`.`create_by`, `ods`.`ods_mg_short_link_url`.`creator_id`, hours_add(`ods`.`ods_mg_short_link_url`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_short_link_url`.`update_by`, hours_add(`ods`.`ods_mg_short_link_url`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_short_link_url`.`del_flag`, `ods`.`ods_mg_short_link_url`.`campaign_id`
FROM `ods`.`ods_mg_short_link_url`
WHERE `ods`.`ods_mg_short_link_url`.`del_flag` = 0;
