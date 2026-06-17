CREATE VIEW `dim`.`dim_short_play_info_view`
(
  `short_play_id`,
  `short_play_code`,
  `total_episodes`,
  `origin_release_time`,
  `short_play_name`,
  `short_play_name_alias`,
  `short_play_type`,
  `short_play_business`,
  `short_play_screenwriter`,
  `short_play_chief_editor_of`,
  `short_play_chief_editor_of_z`,
  `short_play_content_team`,
  `language_code`,
  `language_name`,
  `label_name`
) AS
SELECT `ods`.`a`.`id` AS `short_play_id`, `ods`.`a`.`short_play_code`, `ods`.`a`.`total_episodes`, `ods`.`a`.`origin_release_time`, `ods`.`a`.`short_play_name`, `ods`.`a`.`short_play_name_alias`, `ods`.`a`.`short_play_type`, `ods`.`a`.`short_play_business`, `ods`.`a`.`short_play_screenwriter`, `ods`.`a`.`short_play_chief_editor_of`, `ods`.`a`.`short_play_chief_editor_of_z`, `ods`.`a`.`short_play_content_team`, array_join(`b`.`language_code`, ',') AS `language_code`, array_join(`b`.`language_name`, ',') AS `language_name`, `c`.`label_name`
FROM `ods`.`ods_mg_short_play` AS `a` LEFT OUTER JOIN (SELECT `ods`.`ods_mg_short_play_language`.`short_play_code`, array_agg(DISTINCT `ods`.`ods_mg_short_play_language`.`language_code` ORDER BY `ods`.`ods_mg_short_play_language`.`language_code` ASC) AS `language_code`, array_agg(DISTINCT `ods`.`ods_mg_short_play_language`.`language_name` ORDER BY `ods`.`ods_mg_short_play_language`.`language_name` ASC) AS `language_name`
FROM `ods`.`ods_mg_short_play_language`
GROUP BY 1) `b` ON `ods`.`a`.`short_play_code` = `b`.`short_play_code` LEFT OUTER JOIN (SELECT `ods`.`t1`.`short_play_id`, array_join(array_agg(DISTINCT `ods`.`t2`.`label_name` ORDER BY `ods`.`t2`.`label_name` ASC), ',') AS `label_name`
FROM `ods`.`ods_mg_short_play_label` AS `t1` LEFT OUTER JOIN `ods`.`ods_mg_label` AS `t2` ON `ods`.`t1`.`label_id` = `ods`.`t2`.`id`
GROUP BY 1) `c` ON `ods`.`a`.`id` = `c`.`short_play_id`;
