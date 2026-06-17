CREATE VIEW `dim`.`dim_resource_recommend_view`
(
  `id` COMMENT "主键id",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `language_code` COMMENT "语言类型",
  `recommend_name` COMMENT "推荐名称",
  `resource_type` COMMENT "资源位 0-开屏页",
  `device_type` COMMENT "设备类型",
  `skip_type` COMMENT "跳转类型 0-短剧 1-h5 2-Native",
  `skip_value` COMMENT "跳转内容 可以为短剧id、h5链接、Native值",
  `is_long_term` COMMENT "是否长期有效 0-否 1-是",
  `start_datetime` COMMENT "推荐开始时间",
  `end_datetime` COMMENT "推荐结束时间",
  `resource_map` COMMENT "资源图",
  `button_colour` COMMENT "按钮颜色",
  `button_text` COMMENT "按钮文字",
  `weight` COMMENT "权重",
  `resource_status` COMMENT "状态 0-禁用 1-启用",
  `resource_map_shrink` COMMENT "资源图(收缩)地址最大长度不能超过512字符",
  `short_play_id` COMMENT "短剧id",
  `country_code` COMMENT "国家短码,多个用,号隔开",
  `campaign_url` COMMENT "常规营销活动url",
  `extend_field` COMMENT "扩展字段，它是一个json对象:adsType-资源类型（1-图片，2-视频），adsTitle-广告标题，adsVideoId-视频id，adsText-广告描述，adsContent-引导文案,picFlag-图标,campaignId-活动ID,campaignName-活动名称",
  `create_by` COMMENT "创建者",
  `create_user_id` COMMENT "创建者ID",
  `audiences_ids`
) AS
SELECT `ods`.`ods_mg_resource_recommend`.`id`, hours_add(`ods`.`ods_mg_resource_recommend`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_resource_recommend`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_resource_recommend`.`update_by`, `ods`.`ods_mg_resource_recommend`.`del_flag`, `ods`.`ods_mg_resource_recommend`.`language_code`, `ods`.`ods_mg_resource_recommend`.`recommend_name`, `ods`.`ods_mg_resource_recommend`.`resource_type`, `ods`.`ods_mg_resource_recommend`.`device_type`, `ods`.`ods_mg_resource_recommend`.`skip_type`, `ods`.`ods_mg_resource_recommend`.`skip_value`, `ods`.`ods_mg_resource_recommend`.`is_long_term`, hours_add(`ods`.`ods_mg_resource_recommend`.`start_datetime`, 8) AS `start_datetime`, hours_add(`ods`.`ods_mg_resource_recommend`.`end_datetime`, 8) AS `end_datetime`, `ods`.`ods_mg_resource_recommend`.`resource_map`, `ods`.`ods_mg_resource_recommend`.`button_colour`, `ods`.`ods_mg_resource_recommend`.`button_text`, `ods`.`ods_mg_resource_recommend`.`weight`, `ods`.`ods_mg_resource_recommend`.`resource_status`, `ods`.`ods_mg_resource_recommend`.`resource_map_shrink`, `ods`.`ods_mg_resource_recommend`.`short_play_id`, `ods`.`ods_mg_resource_recommend`.`country_code`, `ods`.`ods_mg_resource_recommend`.`campaign_url`, `ods`.`ods_mg_resource_recommend`.`extend_field`, `ods`.`ods_mg_resource_recommend`.`create_by`, `ods`.`ods_mg_resource_recommend`.`create_user_id`, `ods`.`ods_mg_resource_recommend`.`audiences_ids`
FROM `ods`.`ods_mg_resource_recommend`;
