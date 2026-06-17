CREATE VIEW `dwd`.`dwd_ad_mg_admob_income_view`
(
  `dt` COMMENT "stat_date 日期utc8,主要用此字段来统计数据",
  `id` COMMENT "主键ID",
  `country` COMMENT "投放国家",
  `app` COMMENT "应用ID",
  `platform` COMMENT "操作系统平台",
  `ad_unit` COMMENT "广告单元id",
  `estimated_earnings` COMMENT "AdMob 发布商的估算收入",
  `create_time` COMMENT "创建时间-落数据库时间（通常没用）",
  `update_time` COMMENT "更新时间"
) AS
SELECT `ods`.`ods_mg_admob_income`.`stat_date` AS `dt`, `ods`.`ods_mg_admob_income`.`id`, `ods`.`ods_mg_admob_income`.`country`, `ods`.`ods_mg_admob_income`.`app`, `ods`.`ods_mg_admob_income`.`platform`, `ods`.`ods_mg_admob_income`.`ad_unit`, `ods`.`ods_mg_admob_income`.`estimated_earnings`, hours_add(`ods`.`ods_mg_admob_income`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_admob_income`.`update_time`, 8) AS `update_time`
FROM `ods`.`ods_mg_admob_income`;
