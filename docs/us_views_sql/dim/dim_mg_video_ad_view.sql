CREATE VIEW `dim`.`dim_mg_video_ad_view`
(
  `id` COMMENT "主键ID",
  `material_id` COMMENT "依赖素材id",
  `material_title` COMMENT "素材标题",
  `campaign_id` COMMENT "系列id",
  `campaign_name` COMMENT "系列名称",
  `ad_group_id` COMMENT "广告组id",
  `ad_group_name` COMMENT "广告组名称",
  `ad_id` COMMENT "广告id",
  `ad_name` COMMENT "广告名称",
  `ad_operation_status` COMMENT "广告的操作状态(1.启用状态，2.未启用，3.冻结（无法再次启用）)",
  `ad_create_time` COMMENT "广告创建时间",
  `ad_disable_time` COMMENT "广告最后停用时间",
  `ad_user_id` COMMENT "广告账号id",
  `media_type` COMMENT "广告渠道 1 tiktok,2 facebook",
  `video_id` COMMENT "视频id",
  `video_create_time` COMMENT "视频创建时间",
  `media_material_id` COMMENT "第三方媒体id",
  `identity_id` COMMENT "身份id",
  `pixel_id` COMMENT "pixel_id",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间"
) AS
SELECT `ods`.`ods_mg_video_ad`.`id`, `ods`.`ods_mg_video_ad`.`material_id`, `ods`.`ods_mg_video_ad`.`material_title`, `ods`.`ods_mg_video_ad`.`campaign_id`, `ods`.`ods_mg_video_ad`.`campaign_name`, `ods`.`ods_mg_video_ad`.`ad_group_id`, `ods`.`ods_mg_video_ad`.`ad_group_name`, `ods`.`ods_mg_video_ad`.`ad_id`, `ods`.`ods_mg_video_ad`.`ad_name`, `ods`.`ods_mg_video_ad`.`ad_operation_status`, hours_add(`ods`.`ods_mg_video_ad`.`ad_create_time`, 8) AS `ad_create_time`, hours_add(`ods`.`ods_mg_video_ad`.`ad_disable_time`, 8) AS `ad_disable_time`, `ods`.`ods_mg_video_ad`.`ad_user_id`, `ods`.`ods_mg_video_ad`.`media_type`, `ods`.`ods_mg_video_ad`.`video_id`, hours_add(`ods`.`ods_mg_video_ad`.`video_create_time`, 8) AS `video_create_time`, `ods`.`ods_mg_video_ad`.`media_material_id`, `ods`.`ods_mg_video_ad`.`identity_id`, `ods`.`ods_mg_video_ad`.`pixel_id`, hours_add(`ods`.`ods_mg_video_ad`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_video_ad`.`update_time`, 8) AS `update_time`
FROM `ods`.`ods_mg_video_ad`;
