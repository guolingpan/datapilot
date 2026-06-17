CREATE VIEW `dwd`.`dwd_flow_app_audiences_event_view`
(
  `dt` COMMENT "日期，北京时间",
  `event_id` COMMENT "事件id",
  `event_name` COMMENT "事件名（英文名）",
  `event_chinese_name` COMMENT "事件中文名",
  `event_time` COMMENT "事件发生时间（UTC+8）",
  `user_id` COMMENT "用户user_id",
  `monetization_id` COMMENT "变现策略ID",
  `audience_id` COMMENT "受众群ID",
  `event_extra` COMMENT "用户信息，json字符串，包含：国家、语言、应用版本,{'countryCode':'','language':'','version':''}"
) AS
SELECT `src`.`src_app_audiences_event`.`day` AS `dt`, `src`.`src_app_audiences_event`.`event_id`, `src`.`src_app_audiences_event`.`event_name`, `src`.`src_app_audiences_event`.`event_chinese_name`, hours_add(`src`.`src_app_audiences_event`.`event_time`, 8) AS `event_time`, `src`.`src_app_audiences_event`.`uid` AS `user_id`, `src`.`src_app_audiences_event`.`monetization_id`, `src`.`src_app_audiences_event`.`audiences_id`, `src`.`src_app_audiences_event`.`event_extra`
FROM `src`.`src_app_audiences_event`;
