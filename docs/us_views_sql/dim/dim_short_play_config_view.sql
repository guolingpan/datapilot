CREATE VIEW `dim`.`dim_short_play_config_view`
(
  `id` COMMENT "主键id",
  `short_play_id` COMMENT "短剧id",
  `level` COMMENT "级别",
  `country_code` COMMENT "国家短码",
  `unlock_type` COMMENT "解锁类型（1 金币，2 广告，3 金币+广告）",
  `unlock_style` COMMENT "解锁展示样式（1 半屏，2 弹框）",
  `unlock_type_ab` COMMENT "解锁类型为广告+金币时 解锁流程（1 同时展示，2 先金币后广告，3 先广告后金币 ）",
  `lock_begin` COMMENT "收费卡点、从第X集开始收费",
  `episode_price` COMMENT "单集价格（单位：金币 100=$1）",
  `revision` COMMENT "乐观锁",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `platform` COMMENT "安卓: 1苹果 : 2",
  `ad_unlock_num` COMMENT "广告解锁次数",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_short_play_config`.`id`, `ods`.`ods_mg_short_play_config`.`short_play_id`, `ods`.`ods_mg_short_play_config`.`level`, `ods`.`ods_mg_short_play_config`.`country_code`, `ods`.`ods_mg_short_play_config`.`unlock_type`, `ods`.`ods_mg_short_play_config`.`unlock_style`, `ods`.`ods_mg_short_play_config`.`unlock_type_ab`, `ods`.`ods_mg_short_play_config`.`lock_begin`, `ods`.`ods_mg_short_play_config`.`episode_price`, `ods`.`ods_mg_short_play_config`.`revision`, `ods`.`ods_mg_short_play_config`.`create_by`, hours_add(`ods`.`ods_mg_short_play_config`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_short_play_config`.`update_by`, hours_add(`ods`.`ods_mg_short_play_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_short_play_config`.`remark`, `ods`.`ods_mg_short_play_config`.`platform`, `ods`.`ods_mg_short_play_config`.`ad_unlock_num`, `ods`.`ods_mg_short_play_config`.`del_flag`
FROM `ods`.`ods_mg_short_play_config`;
