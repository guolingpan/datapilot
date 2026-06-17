CREATE VIEW `ads`.`ads_bi_short_play_sub_renewal_view`
(
  `dt` COMMENT "自然订阅日期",
  `channel` COMMENT "渠道,媒体",
  `short_play_code` COMMENT "短剧(归因剧code)",
  `app_language` COMMENT "app语言",
  `sub_unt` COMMENT "首订用户数",
  `renewal_1_unt` COMMENT "续订1次人数",
  `renewal_1_rate` COMMENT "续订1次率",
  `renewal_2_unt` COMMENT "续订2次人数",
  `renewal_2_rate` COMMENT "续订2次率",
  `renewal_3_unt` COMMENT "续订3次人数",
  `renewal_3_rate` COMMENT "续订3次率",
  `renewal_4_unt` COMMENT "续订4次人数",
  `renewal_4_rate` COMMENT "续订4次率",
  `renewal_5_unt` COMMENT "续订5次人数",
  `renewal_5_rate` COMMENT "续订5次率",
  `renewal_6_unt` COMMENT "续订6次人数",
  `renewal_6_rate` COMMENT "续订6次率",
  `renewal_7_unt` COMMENT "续订7次人数",
  `renewal_7_rate` COMMENT "续订7次率",
  `renewal_8_unt` COMMENT "续订8次人数",
  `renewal_8_rate` COMMENT "续订8次率",
  `renewal_9_unt` COMMENT "续订9次人数",
  `renewal_9_rate` COMMENT "续订9次率",
  `renewal_10_unt` COMMENT "续订10人数",
  `renewal_10_rate` COMMENT "续订10率",
  `renewal_over_10_unt` COMMENT "续订10次以人数",
  `renewal_over_10_rate` COMMENT "续订10次以率"
) AS
SELECT `t1`.`dt`, `t1`.`channel`, `t1`.`short_play_code`, `t1`.`app_language`, `t1`.`sub_unt`, `t1`.`renewal_1_unt`, round(`t1`.`renewal_1_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_2_unt`, round(`t1`.`renewal_2_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_3_unt`, round(`t1`.`renewal_3_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_4_unt`, round(`t1`.`renewal_4_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_5_unt`, round(`t1`.`renewal_5_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_6_unt`, round(`t1`.`renewal_6_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_7_unt`, round(`t1`.`renewal_7_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_8_unt`, round(`t1`.`renewal_8_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_9_unt`, round(`t1`.`renewal_9_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_10_unt`, round(`t1`.`renewal_10_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_over_10_unt`, round(`t1`.`renewal_over_10_unt` / `t1`.`sub_unt`, 4) AS `renewal_over_10_untrate`
FROM (SELECT `dwd`.`a`.`dt`, ifnull(`adm`.`channel`, '自然用户') AS `channel`, coalesce(`adm`.`short_play_code`, `dim`.`sp`.`short_play_code`) AS `short_play_code`, `dwd`.`a`.`app_language`, count(DISTINCT `dwd`.`a`.`user_id`) AS `sub_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 1, `dwd`.`a`.`user_id`, NULL)) AS `renewal_1_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 2, `dwd`.`a`.`user_id`, NULL)) AS `renewal_2_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 3, `dwd`.`a`.`user_id`, NULL)) AS `renewal_3_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 4, `dwd`.`a`.`user_id`, NULL)) AS `renewal_4_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 5, `dwd`.`a`.`user_id`, NULL)) AS `renewal_5_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 6, `dwd`.`a`.`user_id`, NULL)) AS `renewal_6_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 7, `dwd`.`a`.`user_id`, NULL)) AS `renewal_7_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 8, `dwd`.`a`.`user_id`, NULL)) AS `renewal_8_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 9, `dwd`.`a`.`user_id`, NULL)) AS `renewal_9_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 10, `dwd`.`a`.`user_id`, NULL)) AS `renewal_10_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` > 10, `dwd`.`a`.`user_id`, NULL)) AS `renewal_over_10_unt`
FROM `dwd`.`dwd_trade_subscription_user_view` AS `a` LEFT OUTER JOIN (SELECT `dwd`.`dwd_ad_bs_ad_match_view`.`user_id`, `dwd`.`dwd_ad_bs_ad_match_view`.`cp_channel` AS `channel`, `dwd`.`dwd_ad_bs_ad_match_view`.`cp_short_play_code` AS `short_play_code`
FROM `dwd`.`dwd_ad_bs_ad_match_view`
WHERE `dwd`.`dwd_ad_bs_ad_match_view`.`is_stat_report` = 1) `adm` ON `dwd`.`a`.`user_id` = `adm`.`user_id` LEFT OUTER JOIN `dim`.`dim_user_account_view` AS `acc` ON `dwd`.`a`.`user_id` = `dim`.`acc`.`user_id` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `sp` ON `dim`.`acc`.`short_play_id` = `dim`.`sp`.`short_play_id`
WHERE (((`dwd`.`a`.`create_time` >= '2025-04-19') AND (`dwd`.`a`.`create_time` < (current_date()))) AND (`dwd`.`a`.`status` = 1)) AND (`dwd`.`a`.`first_subscription` = 1)
GROUP BY 1, 2, 3, 4) `t1`;
