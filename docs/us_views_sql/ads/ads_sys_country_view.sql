CREATE VIEW `ads`.`ads_sys_country_view`
(
  `id` COMMENT "主键id",
  `country_code` COMMENT "国家编号",
  `country_code_3` COMMENT "国家3位编号",
  `country_numeric_code` COMMENT "国家数字编号",
  `country_name` COMMENT "国家名称",
  `country_name_cn` COMMENT "国家名称中文",
  `city` COMMENT "主要城市、首都",
  `currency_code` COMMENT "币种",
  `language_name` COMMENT "主要语言",
  `latitude` COMMENT "维度",
  `longitude` COMMENT "经度",
  `region` COMMENT "归属区域(七大洲)",
  `region_sub` COMMENT "细分归属区域",
  `region_my` COMMENT "自定义归属区域",
  `calling_code` COMMENT "呼叫号码",
  `region_my_id` COMMENT "归属大洲的id（自定义用参数）",
  `location_id` COMMENT "谷歌campaign的locationId"
) AS
SELECT `ods`.`ods_sys_country`.`id`, `ods`.`ods_sys_country`.`country_code`, `ods`.`ods_sys_country`.`country_code_3`, `ods`.`ods_sys_country`.`country_numeric_code`, `ods`.`ods_sys_country`.`country_name`, `ods`.`ods_sys_country`.`country_name_cn`, `ods`.`ods_sys_country`.`city`, `ods`.`ods_sys_country`.`currency_code`, `ods`.`ods_sys_country`.`language_name`, `ods`.`ods_sys_country`.`latitude`, `ods`.`ods_sys_country`.`longitude`, `ods`.`ods_sys_country`.`region`, `ods`.`ods_sys_country`.`region_sub`, `ods`.`ods_sys_country`.`region_my`, `ods`.`ods_sys_country`.`calling_code`, `ods`.`ods_sys_country`.`region_my_id`, `ods`.`ods_sys_country`.`location_id`
FROM `ods`.`ods_sys_country`;
