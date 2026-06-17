CREATE VIEW `dwd`.`dwd_csum_bs_drama_unlock_view`
(
  `id` COMMENT "主键ID",
  `dt` COMMENT "分区",
  `drama_id` COMMENT "剧集id",
  `user_id` COMMENT "用户id",
  `unlock_method` COMMENT "1.看广告2金币",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "解锁时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `short_play_id` COMMENT "短剧id",
  `episode_num` COMMENT "第几集",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_bs_drama_unlock`.`id`, `ods`.`ods_bs_drama_unlock`.`dt`, `ods`.`ods_bs_drama_unlock`.`drama_id`, `ods`.`ods_bs_drama_unlock`.`user_id`, `ods`.`ods_bs_drama_unlock`.`unlock_method`, `ods`.`ods_bs_drama_unlock`.`create_by`, hours_add(`ods`.`ods_bs_drama_unlock`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_drama_unlock`.`update_by`, hours_add(`ods`.`ods_bs_drama_unlock`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_drama_unlock`.`remark`, `ods`.`ods_bs_drama_unlock`.`short_play_id`, `ods`.`ods_bs_drama_unlock`.`episode_num`, `ods`.`ods_bs_drama_unlock`.`del_flag`
FROM `ods`.`ods_bs_drama_unlock`;
