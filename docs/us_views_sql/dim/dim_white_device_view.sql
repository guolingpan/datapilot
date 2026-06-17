CREATE VIEW `dim`.`dim_white_device_view`
(
  `id` COMMENT "自增id",
  `user_id` COMMENT "用户id",
  `device_code` COMMENT "设备code"
) AS
SELECT `ods`.`ods_bs_white_device`.`id`, `ods`.`ods_bs_white_device`.`user_id`, `ods`.`ods_bs_white_device`.`device_code`
FROM `ods`.`ods_bs_white_device`;
