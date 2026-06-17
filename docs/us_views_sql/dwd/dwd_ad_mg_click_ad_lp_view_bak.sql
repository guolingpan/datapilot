CREATE VIEW `dwd`.`dwd_ad_mg_click_ad_lp_view_bak`
(
  `dt` COMMENT "create_time日期 utc8",
  `id`,
  `day` COMMENT "分区",
  `platform` COMMENT "1 安卓2ios",
  `create_time` COMMENT "点击时间",
  `campaign_id`,
  `event_type` COMMENT "1 页面打开 2点击按钮 3跳转",
  `country_code` COMMENT "区域编码",
  `ad_id` COMMENT "广告id",
  `ad_set_id` COMMENT "广告系列id",
  `campaign_name` COMMENT "campaignname",
  `click_time` COMMENT "点击时间",
  `intranet_ip`,
  `ip_source`,
  `page_type`,
  `public_ip`,
  `referer`,
  `request_id`,
  `resolution_ratio`,
  `short_play_id`,
  `ua`,
  `update_time`,
  `utm_source`
) AS
SELECT date(hours_add(`ods`.`ods_mg_click_ad_lp`.`create_time`, 8)) AS `dt`, `ods`.`ods_mg_click_ad_lp`.`id`, `ods`.`ods_mg_click_ad_lp`.`day`, `ods`.`ods_mg_click_ad_lp`.`platform`, hours_add(`ods`.`ods_mg_click_ad_lp`.`create_time`, 8) AS `hours_add(create_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`campaign_id`, `ods`.`ods_mg_click_ad_lp`.`event_type`, `ods`.`ods_mg_click_ad_lp`.`country_code`, `ods`.`ods_mg_click_ad_lp`.`ad_id`, `ods`.`ods_mg_click_ad_lp`.`ad_set_id`, `ods`.`ods_mg_click_ad_lp`.`campaign_name`, hours_add(`ods`.`ods_mg_click_ad_lp`.`click_time`, 8) AS `hours_add(click_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`intranet_ip`, `ods`.`ods_mg_click_ad_lp`.`ip_source`, `ods`.`ods_mg_click_ad_lp`.`page_type`, `ods`.`ods_mg_click_ad_lp`.`public_ip`, `ods`.`ods_mg_click_ad_lp`.`referer`, `ods`.`ods_mg_click_ad_lp`.`request_id`, `ods`.`ods_mg_click_ad_lp`.`resolution_ratio`, `ods`.`ods_mg_click_ad_lp`.`short_play_id`, `ods`.`ods_mg_click_ad_lp`.`ua`, hours_add(`ods`.`ods_mg_click_ad_lp`.`update_time`, 8) AS `hours_add(update_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`utm_source`
FROM `ods`.`ods_mg_click_ad_lp`
WHERE NOT (`ods`.`ods_mg_click_ad_lp`.`campaign_id` REGEXP '[^0-9]');
