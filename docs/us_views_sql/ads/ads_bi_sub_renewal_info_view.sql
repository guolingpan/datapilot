CREATE VIEW `ads`.`ads_bi_sub_renewal_info_view`
(
  `dt` COMMENT "自然订阅日期",
  `country_code` COMMENT "首次订阅对应的国家",
  `platform` COMMENT "首次订阅对应的平台",
  `app_language` COMMENT "界面语言",
  `channel` COMMENT "渠道",
  `short_play_code` COMMENT "剧code",
  `sub_type` COMMENT "订阅卡类型",
  `sku_id` COMMENT "订阅商品id",
  `sub_unt` COMMENT "首订用户数",
  `renewal_1` COMMENT "续订1次",
  `renewal_2` COMMENT "续订2 次",
  `renewal_3` COMMENT "续订3 次",
  `renewal_4` COMMENT "续订4 次",
  `renewal_5` COMMENT "续订5 次",
  `renewal_6` COMMENT "续订6 次",
  `renewal_7` COMMENT "续订7 次",
  `renewal_8` COMMENT "续订8 次",
  `renewal_9` COMMENT "续订9 次",
  `renewal_10` COMMENT "续订10次",
  `renewal_over_10` COMMENT "续订10次以上"
) AS
SELECT `y`.`dt`, `y`.`country_code`, `y`.`platform`, `y`.`app_language`, `y`.`channel`, `y`.`short_play_code`, `y`.`sub_type`, `y`.`sku_id`, count(1) AS `sub_unt`, count(if(`y`.`renewal_count` >= 1, 1, NULL)) AS `续订1次`, count(if(`y`.`renewal_count` >= 2, 1, NULL)) AS `续订2次`, count(if(`y`.`renewal_count` >= 3, 1, NULL)) AS `续订3次`, count(if(`y`.`renewal_count` >= 4, 1, NULL)) AS `续订4次`, count(if(`y`.`renewal_count` >= 5, 1, NULL)) AS `续订5次`, count(if(`y`.`renewal_count` >= 6, 1, NULL)) AS `续订6次`, count(if(`y`.`renewal_count` >= 7, 1, NULL)) AS `续订7次`, count(if(`y`.`renewal_count` >= 8, 1, NULL)) AS `续订8次`, count(if(`y`.`renewal_count` >= 9, 1, NULL)) AS `续订9次`, count(if(`y`.`renewal_count` >= 10, 1, NULL)) AS `续订10次`, count(if(`y`.`renewal_count` > 10, 1, NULL)) AS `续订10次以上`
FROM (SELECT `v`.`dt`, `v`.`country_code`, `v`.`platform`, `v`.`sub_type`, `v`.`sku_id`, `v`.`user_id`, `v`.`app_language`, ifnull(`adm`.`channel`, '自然用户') AS `channel`, coalesce(`adm`.`short_play_code`, `dim`.`sp`.`short_play_code`) AS `short_play_code`, `v`.`renewal_count`
FROM (SELECT date(`dwd`.`a`.`create_time`) AS `dt`, `dwd`.`a`.`user_id`, `dwd`.`a`.`sku_id`, `dwd`.`a`.`platform`, `dwd`.`a`.`country_code`, `dwd`.`a`.`app_language`, `dwd`.`a`.`first_subscription_order_no`, `dwd`.`a`.`create_time`, `dwd`.`a`.`renewal_count`, CASE WHEN (`dim`.`b`.`duration` = 7) THEN 'week_card' WHEN (`dim`.`b`.`duration` = 31) THEN 'month_card' WHEN (`dim`.`b`.`duration` = 365) THEN 'year_card' END AS `sub_type`, row_number() OVER (PARTITION BY `dwd`.`a`.`first_subscription_order_no` ORDER BY `dwd`.`a`.`create_time` ASC, `dwd`.`a`.`id` ASC ) AS `rk_asc`
FROM `dwd`.`dwd_trade_subscription_user_view` AS `a` LEFT OUTER JOIN `dim`.`dim_sub_product_info_view` AS `b` ON `dwd`.`a`.`product_id` = `dim`.`b`.`product_id`
WHERE (`dwd`.`a`.`create_time` >= '2025-04-19') AND (`dwd`.`a`.`status` = 1)) `v` LEFT OUTER JOIN (SELECT `dwd`.`dwd_ad_bs_ad_match_view`.`user_id`, `dwd`.`dwd_ad_bs_ad_match_view`.`cp_channel` AS `channel`, `dwd`.`dwd_ad_bs_ad_match_view`.`cp_short_play_code` AS `short_play_code`
FROM `dwd`.`dwd_ad_bs_ad_match_view`
WHERE `dwd`.`dwd_ad_bs_ad_match_view`.`is_stat_report` = 1) `adm` ON `v`.`user_id` = `adm`.`user_id` LEFT OUTER JOIN `dim`.`dim_user_account_view` AS `acc` ON `v`.`user_id` = `dim`.`acc`.`user_id` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `sp` ON `dim`.`acc`.`short_play_id` = `dim`.`sp`.`short_play_id`
WHERE `v`.`rk_asc` = 1) `y`
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8;
