CREATE VIEW `dim`.`dim_mg_marketing_link_view`
(
  `id` COMMENT "id主键",
  `link_title` COMMENT "标题",
  `page_title` COMMENT "页面标题",
  `link_url` COMMENT "链接地址",
  `share_main_title` COMMENT "分享主标题",
  `share_sub_title` COMMENT "分享副标题",
  `language` COMMENT "语言",
  `icont_url` COMMENT "图标",
  `status` COMMENT "状态 0 = 停用，1 = 启用",
  `snow_id` COMMENT "雪花ID",
  `page_draft` COMMENT "页面信息草稿",
  `page_info` COMMENT "页面信息",
  `latest_save_time` COMMENT "最近一次保存时间",
  `latest_release_time` COMMENT "最近一次发布时间",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_marketing_link`.`id`, `ods`.`ods_mg_marketing_link`.`link_title`, `ods`.`ods_mg_marketing_link`.`page_title`, `ods`.`ods_mg_marketing_link`.`link_url`, `ods`.`ods_mg_marketing_link`.`share_main_title`, `ods`.`ods_mg_marketing_link`.`share_sub_title`, `ods`.`ods_mg_marketing_link`.`language`, `ods`.`ods_mg_marketing_link`.`icont_url`, `ods`.`ods_mg_marketing_link`.`status`, `ods`.`ods_mg_marketing_link`.`snow_id`, `ods`.`ods_mg_marketing_link`.`page_draft`, `ods`.`ods_mg_marketing_link`.`page_info`, hours_add(`ods`.`ods_mg_marketing_link`.`latest_save_time`, 8) AS `latest_save_time`, hours_add(`ods`.`ods_mg_marketing_link`.`latest_release_time`, 8) AS `latest_release_time`, `ods`.`ods_mg_marketing_link`.`create_by`, hours_add(`ods`.`ods_mg_marketing_link`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_marketing_link`.`update_by`, hours_add(`ods`.`ods_mg_marketing_link`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_marketing_link`.`remark`, `ods`.`ods_mg_marketing_link`.`del_flag`
FROM `ods`.`ods_mg_marketing_link`;
