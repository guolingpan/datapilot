CREATE VIEW `dwd`.`dwd_ad_incentive_ad_view`
(
  `id`,
  `user_id` COMMENT "用户id",
  `dt` COMMENT "日期(天)",
  `ad_today_times` COMMENT "当天曝光次数",
  `ad_total_times` COMMENT "历史曝光次数",
  `ad3_day_times` COMMENT "3天曝光次数",
  `ad7_day_times` COMMENT "7天曝光次数",
  `ad30_day_times` COMMENT "30天曝光次数",
  `is_last` COMMENT "是否用户的最后一条"
) AS
SELECT `ods`.`ods_bs_incentive_ad`.`id`, `ods`.`ods_bs_incentive_ad`.`user_id`, `ods`.`ods_bs_incentive_ad`.`date` AS `dt`, `ods`.`ods_bs_incentive_ad`.`ad_today_times`, `ods`.`ods_bs_incentive_ad`.`ad_total_times`, `ods`.`ods_bs_incentive_ad`.`ad3_day_times`, `ods`.`ods_bs_incentive_ad`.`ad7_day_times`, `ods`.`ods_bs_incentive_ad`.`ad30_day_times`, `ods`.`ods_bs_incentive_ad`.`is_last`
FROM `ods`.`ods_bs_incentive_ad`;
