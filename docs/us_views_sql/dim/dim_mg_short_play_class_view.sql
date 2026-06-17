CREATE VIEW `dim`.`dim_mg_short_play_class_view`
(
  `id` COMMENT "主键id",
  `class_id` COMMENT "类目id",
  `short_play_id` COMMENT "短剧id",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `remark` COMMENT "备注",
  `sort` COMMENT "排序",
  `one_storey_class_id` COMMENT "一级类目ID"
) AS
SELECT `ods`.`ods_mg_short_play_class`.`id`, `ods`.`ods_mg_short_play_class`.`class_id`, `ods`.`ods_mg_short_play_class`.`short_play_id`, `ods`.`ods_mg_short_play_class`.`create_by`, hours_add(`ods`.`ods_mg_short_play_class`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_short_play_class`.`update_by`, hours_add(`ods`.`ods_mg_short_play_class`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_short_play_class`.`del_flag`, `ods`.`ods_mg_short_play_class`.`remark`, `ods`.`ods_mg_short_play_class`.`sort`, `ods`.`ods_mg_short_play_class`.`one_storey_class_id`
FROM `ods`.`ods_mg_short_play_class`;
