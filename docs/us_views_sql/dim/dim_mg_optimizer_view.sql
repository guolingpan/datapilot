CREATE VIEW `dim`.`dim_mg_optimizer_view`
(
  `id` COMMENT "主键ID",
  `user_id` COMMENT "用户ID",
  `optimizer_short_name` COMMENT "优化师缩写",
  `optimizer_group_id` COMMENT "优化师分组ID",
  `notice_status` COMMENT "通知状态：1启用 0 禁用",
  `state` COMMENT "用户状态：（1正常 0停用 -1 删除），同步至用户表",
  `remark` COMMENT "备注",
  `syn_flag` COMMENT "同步标识：0非同步 1 初始化 2 增量",
  `role_type` COMMENT "角色类型：1优化师 2设计师",
  `des_group_id` COMMENT "设计师分组ID",
  `group_leader_type` COMMENT "组员类别：1 组长 0成员",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `del_flag` COMMENT "是否删除:1删除 0 未删除",
  `optimizer_group_name` COMMENT "优化师分组名称"
) AS
SELECT `ods`.`a`.`id`, `ods`.`a`.`user_id`, `ods`.`a`.`optimizer_short_name`, `ods`.`a`.`optimizer_group_id`, `ods`.`a`.`notice_status`, `ods`.`a`.`state`, `ods`.`a`.`remark`, `ods`.`a`.`syn_flag`, `ods`.`a`.`role_type`, `ods`.`a`.`des_group_id`, `ods`.`a`.`group_leader_type`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`del_flag`, `b`.`dict_label`
FROM `ods`.`ods_mg_optimizer` AS `a` LEFT OUTER JOIN (SELECT `ods`.`ods_sys_dict_data`.`dict_sort`, `ods`.`ods_sys_dict_data`.`dict_label`
FROM `ods`.`ods_sys_dict_data`
WHERE `ods`.`ods_sys_dict_data`.`dict_type` = 'optimizer_id_group_map') `b` ON `ods`.`a`.`optimizer_group_id` = `b`.`dict_sort`
WHERE (`ods`.`a`.`optimizer_short_name` != '') AND (`ods`.`a`.`optimizer_short_name` IS NOT NULL);
