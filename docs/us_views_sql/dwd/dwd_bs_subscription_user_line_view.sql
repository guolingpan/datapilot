CREATE VIEW `dwd`.`dwd_bs_subscription_user_line_view`
(
  `id` COMMENT "订阅主键，与积分流水 business_field 对齐",
  `user_id` COMMENT "用户ID",
  `sub_real_dollar` COMMENT "实付美元(ODS real_dollar，对齐验证SQL)",
  `sub_dollar` COMMENT "支付美元(ODS dollar)",
  `sub_status` COMMENT "订阅状态",
  `update_time` COMMENT "更新时间(UTC+8)"
) AS
SELECT `t`.`id`, `t`.`user_id`, `t`.`sub_real_dollar`, `t`.`sub_dollar`, `t`.`sub_status`, `t`.`update_time`
FROM (SELECT `ods`.`s`.`id`, `ods`.`s`.`user_id`, `ods`.`s`.`real_dollar` AS `sub_real_dollar`, `ods`.`s`.`dollar` AS `sub_dollar`, `ods`.`s`.`status` AS `sub_status`, hours_add(`ods`.`s`.`update_time`, 8) AS `update_time`, row_number() OVER (PARTITION BY `ods`.`s`.`id` ORDER BY hours_add(`ods`.`s`.`update_time`, 8) DESC ) AS `rn`
FROM `ods`.`ods_bs_subscription_user` AS `s`
WHERE ((ifnull(`ods`.`s`.`del_flag`, 0)) = 0) AND (`ods`.`s`.`status` IN (1, 2, 5))) `t`
WHERE `t`.`rn` = 1;
