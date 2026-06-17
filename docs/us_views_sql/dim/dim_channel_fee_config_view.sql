CREATE VIEW `dim`.`dim_channel_fee_config_view`
(
  `id` COMMENT "ID主键",
  `channel` COMMENT "渠道  通道费：1：GooglePlay 2.AppStore 
返点比例：1.TikTok 2.FaceBook",
  `channel_type` COMMENT "渠道类型 1：返点比例 2：通道费",
  `rate` COMMENT "返点比例/通道费",
  `start_time` COMMENT "开始时间（毫秒）时间戳",
  `end_time` COMMENT "结束时间（毫秒）时间戳",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_channel_fee_config`.`id`, `ods`.`ods_mg_channel_fee_config`.`channel`, `ods`.`ods_mg_channel_fee_config`.`channel_type`, `ods`.`ods_mg_channel_fee_config`.`rate`, from_unixtime(`ods`.`ods_mg_channel_fee_config`.`start_time` / 1000) AS `start_time`, from_unixtime(`ods`.`ods_mg_channel_fee_config`.`end_time` / 1000) AS `end_time`, `ods`.`ods_mg_channel_fee_config`.`create_by`, hours_add(`ods`.`ods_mg_channel_fee_config`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_channel_fee_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_channel_fee_config`.`update_by`, `ods`.`ods_mg_channel_fee_config`.`del_flag`
FROM `ods`.`ods_mg_channel_fee_config`
WHERE `ods`.`ods_mg_channel_fee_config`.`del_flag` = 0;
