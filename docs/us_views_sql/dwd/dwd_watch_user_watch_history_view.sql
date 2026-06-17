CREATE VIEW `dwd`.`dwd_watch_user_watch_history_view`
(
  `id` COMMENT "主键ID",
  `dt` COMMENT "分区",
  `watch_time` COMMENT "观看的时间数(比如观看到第几秒)",
  `user_id` COMMENT "用户id",
  `drama_id` COMMENT "剧集id",
  `last_watch_time` COMMENT "最后一次观看时间",
  `cover_id` COMMENT "短剧图片",
  `episode_num` COMMENT "第几集",
  `max_episode_num` COMMENT "观看的最大集数",
  `short_play_name` COMMENT "短剧名称",
  `total_episodes` COMMENT "总集数",
  `short_play_id` COMMENT "短剧id",
  `video_duration` COMMENT "视频时长单位s",
  `finished_reading` COMMENT "是否已看完1是2否",
  `watched_max_episode_num` COMMENT "已观看的最大集数"
) AS
SELECT `ods`.`ods_bs_watch_history`.`id`, `ods`.`ods_bs_watch_history`.`dt`, `ods`.`ods_bs_watch_history`.`watch_time`, `ods`.`ods_bs_watch_history`.`user_id`, `ods`.`ods_bs_watch_history`.`drama_id`, hours_add(`ods`.`ods_bs_watch_history`.`last_watch_time`, 8) AS `last_watch_time`, `ods`.`ods_bs_watch_history`.`cover_id`, `ods`.`ods_bs_watch_history`.`episode_num`, `ods`.`ods_bs_watch_history`.`max_episode_num`, `ods`.`ods_bs_watch_history`.`short_play_name`, `ods`.`ods_bs_watch_history`.`total_episodes`, `ods`.`ods_bs_watch_history`.`short_play_id`, `ods`.`ods_bs_watch_history`.`video_duration`, `ods`.`ods_bs_watch_history`.`finished_reading`, `ods`.`ods_bs_watch_history`.`watched_max_episode_num`
FROM `ods`.`ods_bs_watch_history`;
