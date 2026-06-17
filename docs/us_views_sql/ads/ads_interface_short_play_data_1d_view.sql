CREATE VIEW `ads`.`ads_interface_short_play_data_1d_view`
(
  `stat_date` COMMENT "统计日期",
  `drama_id` COMMENT "短剧code",
  `drama_name` COMMENT "短剧name",
  `first_launch_time` COMMENT "首次投放时间（查看规则：取该短剧在任一平台的首次上架时间，精确到时分秒）",
  `continuous_launch_days` COMMENT "持续投放天数",
  `paid_checkpoint_chapter_info` COMMENT "付费卡点信息，最大免费集数",
  `recharge_amount` COMMENT "充值金额（单位：元）小数点精确到两位",
  `launch_consumption` COMMENT "投放消耗金额（单位：元）小数点精确到两位",
  `recharge_order_count` COMMENT "充值订单数",
  `paying_users_count` COMMENT "充值人数（付费 UV）",
  `viewer_count` COMMENT "进入播放器人数",
  `repeat_paying_uv` COMMENT "复冲 UV（单剧有过两次以上充值的用户数）",
  `paywall_count` COMMENT "付费墙展示 UV",
  `paywall_rate` COMMENT "到墙率（付费墙展示 UV/观看人数）小数点精确到两位",
  `recharge_rate` COMMENT "充值率（充值人数/观看人数）小数点精确到两位",
  `arpu` COMMENT "Arpu（充值金额/观看人数）小数点精确到两位",
  `arppu` COMMENT "Arppu（充值金额/充值人数）小数点精确到两位",
  `chapter_completion_rate` COMMENT "by章节完播率",
  `chapter_bounce_rate` COMMENT "by章节跳出率",
  `material_quantity` COMMENT "素材量（个）",
  `ad_plan_quantity` COMMENT "广告计划量（个）",
  `new_amt` COMMENT "剧归因用户的充值金额",
  `match_unt` COMMENT "归因成功的下载用户数",
  `roi` COMMENT "ROI(该剧归因用户的充值金额/投放成本)",
  `cpi` COMMENT "CPI（投放成本/归因成功的下载用户数）小数点精确到两位",
  `paid_cpa` COMMENT "付费CPA（投放成本/充值人数）小数点精确到两位",
  `etl_tm` COMMENT "清洗时间"
) AS
SELECT `ads`.`ads_interface_short_play_data_1d`.`stat_date`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`drama_id`, 0) AS `drama_id`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`drama_name`, '无') AS `drama_name`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`first_launch_time`, '9999-12-31 23:59:59') AS `first_launch_time`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`continuous_launch_days`, 0) AS `continuous_launch_days`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`paid_checkpoint_chapter_info`, 0) AS `paid_checkpoint_chapter_info`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`recharge_amount` AS DECIMAL128(20,2)), 0) AS `recharge_amount`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`launch_consumption` AS DECIMAL128(20,2)), 0) AS `launch_consumption`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`recharge_order_count`, 0) AS `recharge_order_count`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`paying_users_count`)) AS INT) AS `paying_users_count`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`viewer_count`)) AS INT) AS `viewer_count`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`repeat_paying_uv`)) AS INT) AS `repeat_paying_uv`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`paywall_count`)) AS INT) AS `paywall_count`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`paywall_rate` AS DECIMAL128(20,2)), 0) AS `paywall_rate`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`recharge_rate` AS DECIMAL128(20,2)), 0) AS `recharge_rate`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`arpu` AS DECIMAL128(20,2)), 0) AS `arpu`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`arppu` AS DECIMAL128(20,2)), 0) AS `arppu`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`chapter_completion_rate` AS DECIMAL128(20,2)), 0) AS `chapter_completion_rate`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`chapter_bounce_rate` AS DECIMAL128(20,2)), 0) AS `chapter_bounce_rate`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`material_quantity`)) AS INT) AS `material_quantity`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`ad_plan_quantity`, 0) AS `ad_plan_quantity`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`new_amt` AS DECIMAL128(20,2)), 0) AS `new_amt`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`match_unt`)) AS INT) AS `match_unt`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`roi` AS DECIMAL128(20,2)), 0) AS `roi`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`cpi` AS DECIMAL128(20,2)), 0) AS `cpi`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`paid_cpa` AS DECIMAL128(20,2)), 0) AS `paid_cpa`, `ads`.`ads_interface_short_play_data_1d`.`etl_tm`
FROM `ads`.`ads_interface_short_play_data_1d`;
