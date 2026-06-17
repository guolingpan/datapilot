CREATE VIEW `dwm`.`dwm_trade_user_order_research_view`
(
  `dt`,
  `user_id`,
  `sku_id`,
  `sku_type`,
  `order_type`,
  `platform`,
  `order_status`,
  `app_version`,
  `app_language`,
  `campaign_id`,
  `campaign_id_v5`,
  `ad_match_id`,
  `ad_match_id_v5`,
  `short_play_id`,
  `episode`,
  `reg_tm`,
  `reg_days`,
  `reg_device_id`,
  `reg_country_code`,
  `reg_platform`,
  `fst_unlock_sp_id`,
  `country_code`,
  `sku_name`,
  `pay_cnt`,
  `pay_amt`,
  `pay_net_amt`,
  `fst_tm`,
  `lst_tm`,
  `etl_tm`
) AS
SELECT `dwm`.`dwm_trade_user_order_research_1d`.`dt`, `dwm`.`dwm_trade_user_order_research_1d`.`user_id`, `dwm`.`dwm_trade_user_order_research_1d`.`sku_id`, `dwm`.`dwm_trade_user_order_research_1d`.`sku_type`, `dwm`.`dwm_trade_user_order_research_1d`.`order_type`, `dwm`.`dwm_trade_user_order_research_1d`.`platform`, `dwm`.`dwm_trade_user_order_research_1d`.`order_status`, `dwm`.`dwm_trade_user_order_research_1d`.`app_version`, `dwm`.`dwm_trade_user_order_research_1d`.`app_language`, `dwm`.`dwm_trade_user_order_research_1d`.`campaign_id`, `dwm`.`dwm_trade_user_order_research_1d`.`campaign_id_v5`, `dwm`.`dwm_trade_user_order_research_1d`.`ad_match_id`, `dwm`.`dwm_trade_user_order_research_1d`.`ad_match_id_v5`, `dwm`.`dwm_trade_user_order_research_1d`.`short_play_id`, `dwm`.`dwm_trade_user_order_research_1d`.`episode`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_tm`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_days`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_device_id`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_country_code`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_platform`, `dwm`.`dwm_trade_user_order_research_1d`.`fst_unlock_sp_id`, `dwm`.`dwm_trade_user_order_research_1d`.`country_code`, `dwm`.`dwm_trade_user_order_research_1d`.`sku_name`, `dwm`.`dwm_trade_user_order_research_1d`.`pay_cnt`, `dwm`.`dwm_trade_user_order_research_1d`.`pay_amt`, `dwm`.`dwm_trade_user_order_research_1d`.`pay_net_amt`, `dwm`.`dwm_trade_user_order_research_1d`.`fst_tm`, `dwm`.`dwm_trade_user_order_research_1d`.`lst_tm`, `dwm`.`dwm_trade_user_order_research_1d`.`etl_tm`
FROM `dwm`.`dwm_trade_user_order_research_1d`
WHERE `dwm`.`dwm_trade_user_order_research_1d`.`dt` <= '2025-12-31' UNION ALL SELECT `dwm`.`dwm_trade_user_order_1d`.`dt`, `dwm`.`dwm_trade_user_order_1d`.`user_id`, `dwm`.`dwm_trade_user_order_1d`.`sku_id`, `dwm`.`dwm_trade_user_order_1d`.`sku_type`, `dwm`.`dwm_trade_user_order_1d`.`order_type`, `dwm`.`dwm_trade_user_order_1d`.`platform`, `dwm`.`dwm_trade_user_order_1d`.`order_status`, `dwm`.`dwm_trade_user_order_1d`.`app_version`, `dwm`.`dwm_trade_user_order_1d`.`app_language`, `dwm`.`dwm_trade_user_order_1d`.`campaign_id`, `dwm`.`dwm_trade_user_order_1d`.`campaign_id_v5`, `dwm`.`dwm_trade_user_order_1d`.`ad_match_id`, `dwm`.`dwm_trade_user_order_1d`.`ad_match_id_v5`, `dwm`.`dwm_trade_user_order_1d`.`short_play_id`, `dwm`.`dwm_trade_user_order_1d`.`episode`, `dwm`.`dwm_trade_user_order_1d`.`reg_tm`, `dwm`.`dwm_trade_user_order_1d`.`reg_days`, `dwm`.`dwm_trade_user_order_1d`.`reg_device_id`, `dwm`.`dwm_trade_user_order_1d`.`reg_country_code`, `dwm`.`dwm_trade_user_order_1d`.`reg_platform`, `dwm`.`dwm_trade_user_order_1d`.`fst_unlock_sp_id`, `dwm`.`dwm_trade_user_order_1d`.`country_code`, `dwm`.`dwm_trade_user_order_1d`.`sku_name`, `dwm`.`dwm_trade_user_order_1d`.`pay_cnt`, `dwm`.`dwm_trade_user_order_1d`.`pay_amt`, `dwm`.`dwm_trade_user_order_1d`.`pay_net_amt`, `dwm`.`dwm_trade_user_order_1d`.`fst_tm`, `dwm`.`dwm_trade_user_order_1d`.`lst_tm`, `dwm`.`dwm_trade_user_order_1d`.`etl_tm`
FROM `dwm`.`dwm_trade_user_order_1d`
WHERE `dwm`.`dwm_trade_user_order_1d`.`dt` >= '2026-01-01';
