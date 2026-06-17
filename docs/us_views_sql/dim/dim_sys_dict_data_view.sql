CREATE VIEW `dim`.`dim_sys_dict_data_view`
(
  `dict_code` COMMENT "字典编码",
  `dict_sort` COMMENT "字典排序",
  `dict_label` COMMENT "字典标签",
  `dict_value` COMMENT "字典键值",
  `dict_type` COMMENT "字典类型",
  `css_class` COMMENT "样式属性（其他样式扩展）",
  `list_class` COMMENT "表格回显样式",
  `is_default` COMMENT "是否默认（Y是 N否）",
  `status` COMMENT "状态（0正常 1停用）",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注"
) AS
SELECT `ods`.`ods_sys_dict_data`.`dict_code`, `ods`.`ods_sys_dict_data`.`dict_sort`, `ods`.`ods_sys_dict_data`.`dict_label`, `ods`.`ods_sys_dict_data`.`dict_value`, `ods`.`ods_sys_dict_data`.`dict_type`, `ods`.`ods_sys_dict_data`.`css_class`, `ods`.`ods_sys_dict_data`.`list_class`, `ods`.`ods_sys_dict_data`.`is_default`, `ods`.`ods_sys_dict_data`.`status`, `ods`.`ods_sys_dict_data`.`create_by`, hours_add(`ods`.`ods_sys_dict_data`.`create_time`, 8) AS `create_time`, `ods`.`ods_sys_dict_data`.`update_by`, hours_add(`ods`.`ods_sys_dict_data`.`update_time`, 8) AS `update_time`, `ods`.`ods_sys_dict_data`.`remark`
FROM `ods`.`ods_sys_dict_data`;
