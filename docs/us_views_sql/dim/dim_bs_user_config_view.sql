CREATE VIEW `dim`.`dim_bs_user_config_view`
(
  `id` COMMENT "ID主键",
  `user_id` COMMENT "用户id",
  `auto_unlock` COMMENT "是否自动解锁 0 否； 1 是",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "修改时间",
  `language_code` COMMENT "语言简称代码",
  `tripartite_pay_switch` COMMENT "三方支付渠道开关,1表示开启，0或者null表示未开启",
  `sys_language_code` COMMENT "客户端系统语言",
  `renew_status` COMMENT "续订状态 0，表示当前取消连续订阅，1为当前正常连续订阅中",
  `renew_time` COMMENT "续订状态更新时间"
) AS
SELECT `ods`.`ods_bs_user_config`.`id`, `ods`.`ods_bs_user_config`.`user_id`, `ods`.`ods_bs_user_config`.`auto_unlock`, hours_add(`ods`.`ods_bs_user_config`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_bs_user_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_user_config`.`language_code`, `ods`.`ods_bs_user_config`.`tripartite_pay_switch`, `ods`.`ods_bs_user_config`.`sys_language_code`, `ods`.`ods_bs_user_config`.`renew_status`, hours_add(`ods`.`ods_bs_user_config`.`renew_time`, 8) AS `renew_time`
FROM `ods`.`ods_bs_user_config`;
