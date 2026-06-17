CREATE VIEW `dim`.`dim_default_config_view`
(
  `id` COMMENT "主键ID",
  `config_type` COMMENT "配置名",
  `config_name` COMMENT "配置中文名",
  `config_explain` COMMENT "配置解释",
  `config_value` COMMENT "配置值",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `enable` COMMENT "是否启用(0禁用，1启用)"
) AS
SELECT `ods`.`ods_mg_default_config`.`id`, `ods`.`ods_mg_default_config`.`config_type`, `ods`.`ods_mg_default_config`.`config_name`, `ods`.`ods_mg_default_config`.`config_explain`, `ods`.`ods_mg_default_config`.`config_value`, `ods`.`ods_mg_default_config`.`create_by`, hours_add(`ods`.`ods_mg_default_config`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_default_config`.`update_by`, hours_add(`ods`.`ods_mg_default_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_default_config`.`remark`, `ods`.`ods_mg_default_config`.`enable`
FROM `ods`.`ods_mg_default_config`;
