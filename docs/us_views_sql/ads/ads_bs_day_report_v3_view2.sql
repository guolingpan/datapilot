CREATE VIEW `ads`.`ads_bs_day_report_v3_view2`
(
  `dt`,
  `short_play_code`,
  `total_episodes`,
  `origin_release_time`,
  `short_play_name`,
  `short_play_name_alias`,
  `short_play_type`,
  `short_play_business`,
  `short_play_screenwriter`,
  `short_play_chief_editor_of`,
  `short_play_chief_editor_of_z`,
  `short_play_content_team`,
  `language_code`,
  `language_name`,
  `spend`,
  `impressions`,
  `clicks`,
  `new_user_count`,
  `pay_user_count`,
  `new_user_income_fix`,
  `all_pay`,
  `all_ad_income`,
  `new_user_pay_count`,
  `new_user_order_count`,
  `new_user_pay`,
  `new_ad_income_fix`,
  `pv`,
  `button_clicks`,
  `all_income`,
  `all_subscription`,
  `new_user_subscription`,
  `subscription_user_count`,
  `new_user_subscription_count`,
  `subscription_refund_count`,
  `new_user_subscription_refund_count`
) AS
SELECT `ads`.`a`.`dt`, `dim`.`c`.`short_play_code`, `dim`.`c`.`total_episodes`, `dim`.`c`.`origin_release_time`, `dim`.`c`.`short_play_name`, `dim`.`c`.`short_play_name_alias`, `dim`.`c`.`short_play_type`, `dim`.`c`.`short_play_business`, `dim`.`c`.`short_play_screenwriter`, `dim`.`c`.`short_play_chief_editor_of`, `dim`.`c`.`short_play_chief_editor_of_z`, `dim`.`c`.`short_play_content_team`, `dim`.`c`.`language_code`, `dim`.`c`.`language_name`, sum(`ads`.`a`.`spend`) AS `spend`, sum(`ads`.`a`.`impressions`) AS `impressions`, sum(`ads`.`a`.`clicks`) AS `clicks`, sum(`ads`.`a`.`new_user_count`) AS `new_user_count`, sum(`ads`.`a`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`a`.`new_user_income_fix`) AS `new_user_income_fix`, sum(`ads`.`a`.`all_pay`) AS `all_pay`, sum(`ads`.`a`.`all_ad_income_fix`) AS `all_ad_income`, sum(`ads`.`a`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`a`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`a`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`a`.`new_ad_income_fix`) AS `new_ad_income_fix`, sum(`ads`.`a`.`pv`) AS `pv`, sum(`ads`.`a`.`button_clicks`) AS `button_clicks`, sum(`ads`.`a`.`all_income_fix`) AS `all_income`, sum(`ads`.`a`.`all_subscription`) AS `all_subscription`, sum(`ads`.`a`.`new_user_subscription`) AS `new_user_subscription`, sum(`ads`.`a`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`a`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`a`.`subscription_refund_count`) AS `subscription_refund_count`, sum(`ads`.`a`.`new_user_subscription_refund_count`) AS `new_user_subscription_refund_count`
FROM `ads`.`ads_bs_day_report_v3` AS `a` LEFT OUTER JOIN `dim`.`dim_mg_campaign_info_view` AS `b` ON `ads`.`a`.`campaign_id` = `dim`.`b`.`campaign_id` LEFT OUTER JOIN `dim`.`dim_short_play_info_view` AS `c` ON `dim`.`b`.`short_play_code` = `dim`.`c`.`short_play_code`
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 UNION ALL SELECT `ads`.`a`.`dt`, `dim`.`b`.`short_play_code`, `dim`.`b`.`total_episodes`, `dim`.`b`.`origin_release_time`, `dim`.`b`.`short_play_name`, `dim`.`b`.`short_play_name_alias`, `dim`.`b`.`short_play_type`, `dim`.`b`.`short_play_business`, `dim`.`b`.`short_play_screenwriter`, `dim`.`b`.`short_play_chief_editor_of`, `dim`.`b`.`short_play_chief_editor_of_z`, `dim`.`b`.`short_play_content_team`, `dim`.`b`.`language_code`, `dim`.`b`.`language_name`, 0 AS `spend`, 0 AS `impressions`, 0 AS `clicks`, sum(`ads`.`a`.`new_user_count`) AS `new_user_count`, sum(`ads`.`a`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`a`.`new_user_income_fix`) AS `new_user_income_fix`, sum(`ads`.`a`.`all_pay`) AS `all_pay`, sum(`ads`.`a`.`all_ad_income_fix`) AS `all_ad_income`, sum(`ads`.`a`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`a`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`a`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`a`.`new_ad_income_fix`) AS `new_ad_income_fix`, 0 AS `pv`, 0 AS `button_clicks`, sum(`ads`.`a`.`all_pay` + `ads`.`a`.`all_ad_income_fix`) AS `all_income`, sum(`ads`.`a`.`all_subscription`) AS `all_subscription`, sum(`ads`.`a`.`new_user_subscription`) AS `new_user_subscription`, sum(`ads`.`a`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`a`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`a`.`subscription_refund_count`) AS `subscription_refund_count`, sum(`ads`.`a`.`new_user_subscription_refund_count`) AS `new_user_subscription_refund_count`
FROM `ads`.`ads_bs_natural_user_short_play_stats_v3` AS `a` LEFT OUTER JOIN `dim`.`dim_short_play_info_view` AS `b` ON `ads`.`a`.`short_play_id` = `dim`.`b`.`short_play_id`
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14;
