CREATE VIEW `dim`.`dim_short_play_drama_info_view`
(
  `drama_id` COMMENT "集id（主键id）",
  `short_play_id` COMMENT "短剧id",
  `short_play_code` COMMENT "短剧code(对应reel_id)",
  `video_duration` COMMENT "视频时长单位s",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `recommend_content` COMMENT "推荐语",
  `summary` COMMENT "简介",
  `release_time` COMMENT "上架时间",
  `release_status` COMMENT "上架状态'0 未上架 1已上架 2已下架',",
  `episode` COMMENT "第几集",
  `video_type` COMMENT "1剧集 2剧集所属花絮3高能"
) AS
SELECT `ods`.`a`.`id` AS `drama_id`, `ods`.`a`.`short_play_id`, `ods`.`b`.`short_play_code`, `ods`.`a`.`video_duration`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `hours_add(a.create_time, 8)`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `hours_add(a.update_time, 8)`, `ods`.`a`.`remark`, `ods`.`a`.`recommend_content`, `ods`.`a`.`summary`, hours_add(`ods`.`a`.`release_time`, 8) AS `hours_add(a.release_time, 8)`, `ods`.`a`.`release_status`, `ods`.`a`.`episode_num` AS `episode`, `ods`.`a`.`video_type`
FROM `ods`.`ods_mg_drama` AS `a` INNER JOIN `ods`.`ods_mg_short_play` AS `b` ON `ods`.`a`.`short_play_id` = `ods`.`b`.`id`;
