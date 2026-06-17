CREATE VIEW `dim`.`dim_mg_short_play_config_batch_view`
(
  `id` COMMENT "主键id",
  `short_play_id` COMMENT "短剧id",
  `unlock_type` COMMENT "解锁类型（1 金币，2 广告，3 金币+广告）",
  `episode_price` COMMENT "单集价格（单位：金币 100=$1）",
  `lock_begin` COMMENT "收费卡点、从第X集开始收费",
  `ad_unlock_num` COMMENT "广告解锁次数",
  `auto_unlock_num` COMMENT "自动解锁集数（-1，表示余额能解锁的最大集数）",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_short_play_config_batch`.`id`, `ods`.`ods_mg_short_play_config_batch`.`short_play_id`, `ods`.`ods_mg_short_play_config_batch`.`unlock_type`, `ods`.`ods_mg_short_play_config_batch`.`episode_price`, `ods`.`ods_mg_short_play_config_batch`.`lock_begin`, `ods`.`ods_mg_short_play_config_batch`.`ad_unlock_num`, `ods`.`ods_mg_short_play_config_batch`.`auto_unlock_num`, `ods`.`ods_mg_short_play_config_batch`.`create_by`, hours_add(`ods`.`ods_mg_short_play_config_batch`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_short_play_config_batch`.`update_by`, hours_add(`ods`.`ods_mg_short_play_config_batch`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_short_play_config_batch`.`remark`, `ods`.`ods_mg_short_play_config_batch`.`del_flag`
FROM `ods`.`ods_mg_short_play_config_batch`
WHERE `ods`.`ods_mg_short_play_config_batch`.`del_flag` = 0;
