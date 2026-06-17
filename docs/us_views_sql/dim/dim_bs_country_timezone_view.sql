CREATE VIEW `dim`.`dim_bs_country_timezone_view`
(
  `id` COMMENT "主键id",
  `abbr_name` COMMENT "简称",
  `time_zone` COMMENT "时区代码",
  `country_code_3` COMMENT "3位的国家简称",
  `country_name_cn` COMMENT "国家中文名称",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注"
) AS
SELECT `ods`.`ods_bs_country_timezone`.`id`, `ods`.`ods_bs_country_timezone`.`abbr_name`, `ods`.`ods_bs_country_timezone`.`time_zone`, `ods`.`ods_bs_country_timezone`.`country_code_3`, `ods`.`ods_bs_country_timezone`.`country_name_cn`, `ods`.`ods_bs_country_timezone`.`create_by`, hours_add(`ods`.`ods_bs_country_timezone`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_country_timezone`.`update_by`, hours_add(`ods`.`ods_bs_country_timezone`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_country_timezone`.`remark`
FROM `ods`.`ods_bs_country_timezone`;
