CREATE VIEW `dim`.`dim_mg_link_generation_view`
(
  `id` COMMENT "主键id",
  `link_title` COMMENT "链接标题",
  `page_title` COMMENT "页面标题",
  `show_type` COMMENT "展示类型 FULL-全屏 HALF-半屏 INLINE-内嵌",
  `link_status` COMMENT "状态 0-禁用 1-启用",
  `link_address` COMMENT "链接地址",
  `content` COMMENT "内容",
  `link_id` COMMENT "链接ID（雪花ID）",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_link_generation`.`id`, `ods`.`ods_mg_link_generation`.`link_title`, `ods`.`ods_mg_link_generation`.`page_title`, `ods`.`ods_mg_link_generation`.`show_type`, `ods`.`ods_mg_link_generation`.`link_status`, `ods`.`ods_mg_link_generation`.`link_address`, `ods`.`ods_mg_link_generation`.`content`, `ods`.`ods_mg_link_generation`.`link_id`, `ods`.`ods_mg_link_generation`.`create_by`, `ods`.`ods_mg_link_generation`.`create_time`, `ods`.`ods_mg_link_generation`.`update_time`, `ods`.`ods_mg_link_generation`.`update_by`, `ods`.`ods_mg_link_generation`.`del_flag`
FROM `ods`.`ods_mg_link_generation`
WHERE `ods`.`ods_mg_link_generation`.`del_flag` = 0;
