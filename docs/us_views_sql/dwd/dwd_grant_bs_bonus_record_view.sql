CREATE VIEW `dwd`.`dwd_grant_bs_bonus_record_view`
(
  `id` COMMENT "主键ID",
  `bonus` COMMENT "bonus 数",
  `source` COMMENT "金币来源 1 看广告 2签到 3充值 4.看剧减少金币",
  `is_add` COMMENT "1 增加金币 2减少金币",
  `expiry_time` COMMENT "过期时间",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志： 0否1是",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `user_id` COMMENT "用户id",
  `gold_type` COMMENT "金币类型1coins 2boins",
  `expiry_handle` COMMENT "0:未处理过期1 已处理过期",
  `version` COMMENT "版本号",
  `delta_value` COMMENT "过期时,应扣减账户值",
  `be_cost` COMMENT "支出数额",
  `business_id` COMMENT "业务id",
  `order_no` COMMENT "支付订单号",
  `language_code` COMMENT "语言",
  `country_code` COMMENT "国家地区编码"
) AS
SELECT `ods`.`ods_bs_bonus_record`.`id`, `ods`.`ods_bs_bonus_record`.`bonus`, `ods`.`ods_bs_bonus_record`.`source`, `ods`.`ods_bs_bonus_record`.`is_add`, hours_add(`ods`.`ods_bs_bonus_record`.`expiry_time`, 8) AS `expiry_time`, `ods`.`ods_bs_bonus_record`.`create_by`, hours_add(`ods`.`ods_bs_bonus_record`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_bonus_record`.`update_by`, `ods`.`ods_bs_bonus_record`.`del_flag`, hours_add(`ods`.`ods_bs_bonus_record`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_bonus_record`.`remark`, `ods`.`ods_bs_bonus_record`.`user_id`, `ods`.`ods_bs_bonus_record`.`gold_type`, `ods`.`ods_bs_bonus_record`.`expiry_handle`, hours_add(`ods`.`ods_bs_bonus_record`.`version`, 8) AS `version`, `ods`.`ods_bs_bonus_record`.`delta_value`, `ods`.`ods_bs_bonus_record`.`be_cost`, `ods`.`ods_bs_bonus_record`.`business_id`, `ods`.`ods_bs_bonus_record`.`order_no`, `ods`.`ods_bs_bonus_record`.`language_code`, `ods`.`ods_bs_bonus_record`.`country_code`
FROM `ods`.`ods_bs_bonus_record`;
