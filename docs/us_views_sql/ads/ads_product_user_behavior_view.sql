CREATE VIEW `ads`.`ads_product_user_behavior_view`
(
  `dt`,
  `event_id`,
  `user_id`,
  `short_play_code`,
  `event_name`,
  `server_time`,
  `event_time`,
  `platform`,
  `os`,
  `os_version`,
  `model`,
  `ip_address`,
  `app_version`,
  `watch_tm`
) AS
SELECT `dwd`.`dwd_flow_app_event_all_view`.`dt`, `dwd`.`dwd_flow_app_event_all_view`.`event_id`, `dwd`.`dwd_flow_app_event_all_view`.`user_id`, get_json_object(`dwd`.`dwd_flow_app_event_all_view`.`event_extra`, '$.reel_id') AS `short_play_code`, `dwd`.`dwd_flow_app_event_all_view`.`event_name`, `dwd`.`dwd_flow_app_event_all_view`.`server_time`, `dwd`.`dwd_flow_app_event_all_view`.`event_time`, `dwd`.`dwd_flow_app_event_all_view`.`platform`, `dwd`.`dwd_flow_app_event_all_view`.`os`, `dwd`.`dwd_flow_app_event_all_view`.`os_version`, `dwd`.`dwd_flow_app_event_all_view`.`model`, `dwd`.`dwd_flow_app_event_all_view`.`ip_address`, `dwd`.`dwd_flow_app_event_all_view`.`app_version`, get_json_object(`dwd`.`dwd_flow_app_event_all_view`.`event_extra`, '$.seconds') AS `watch_tm`
FROM `dwd`.`dwd_flow_app_event_all_view`
WHERE `dwd`.`dwd_flow_app_event_all_view`.`event_name` IN ('order_click', 'play_time_real', 'like_click', 'activity_share_dick', 'pay_success', 'episode_unlock_ad_success', 'start_to_parse', 'parse_to_jump');
