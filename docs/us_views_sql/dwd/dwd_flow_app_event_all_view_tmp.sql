CREATE VIEW `dwd`.`dwd_flow_app_event_all_view_tmp`
(
  `dt` COMMENT "日期 day utc8",
  `hours` COMMENT "小时 utc8",
  `event_id` COMMENT "事件id",
  `event_name` COMMENT "事件名称",
  `event_extra` COMMENT "扩展属性",
  `event_time` COMMENT "客户端事件时间,utc8",
  `user_id` COMMENT "用户 uid",
  `platform` COMMENT "系统名称,android,ios",
  `sys_language` COMMENT "手机语言",
  `os_version` COMMENT "操作系统版本",
  `device_id` COMMENT "设备id",
  `app_version` COMMENT "app版本",
  `app_language` COMMENT "app语言",
  `ip_address` COMMENT "ip地址",
  `country_code` COMMENT "国家",
  `model` COMMENT "model机型",
  `server_time` COMMENT "服务器接收时间 ,utc8",
  `local_time` COMMENT "localtime,utc8",
  `check_time` COMMENT "checktime,utc8",
  `session_id` COMMENT "会话id",
  `os` COMMENT "os",
  `device_model` COMMENT "device_model",
  `os_language` COMMENT "os_language",
  `product_type` COMMENT "产品形态"
) AS
SELECT `src`.`src_app_event_all`.`day` AS `dt`, mod(`src`.`src_app_event_all`.`hour` + 8, 24) AS `hour`, `src`.`src_app_event_all`.`event_id`, `src`.`src_app_event_all`.`event_name`, `src`.`src_app_event_all`.`event_extra`, hours_add(`src`.`src_app_event_all`.`event_time`, 8) AS `hours_add(event_time, 8)`, `src`.`src_app_event_all`.`uid` AS `user_id`, CASE (lower(`src`.`src_app_event_all`.`system_name`)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 WHEN 'androidTv' THEN 6 ELSE 0 END AS `platform`, `src`.`src_app_event_all`.`language` AS `sys_language`, `src`.`src_app_event_all`.`os_version`, `src`.`src_app_event_all`.`device_id`, `src`.`src_app_event_all`.`app_version`, `src`.`src_app_event_all`.`app_language`, `src`.`src_app_event_all`.`ip_address`, `src`.`src_app_event_all`.`country_code`, `src`.`src_app_event_all`.`model`, hours_add(`src`.`src_app_event_all`.`server_time`, 8) AS `hours_add(server_time, 8)`, hours_add(`src`.`src_app_event_all`.`localtime`, 8) AS `hours_add(localtime,
   8)`, hours_add(`src`.`src_app_event_all`.`checktime`, 8) AS `hours_add(checktime,
   8)`, `src`.`src_app_event_all`.`session_id`, `src`.`src_app_event_all`.`os`, `src`.`src_app_event_all`.`device_model`, `src`.`src_app_event_all`.`os_language`, NULL AS `product_type`
FROM `src`.`src_app_event_all`
WHERE `src`.`src_app_event_all`.`day` < '2025-10-14' UNION ALL SELECT `src`.`src_app_event_all_1h`.`day` AS `dt`, mod(`src`.`src_app_event_all_1h`.`hour` + 8, 24) AS `hour`, `src`.`src_app_event_all_1h`.`event_id`, `src`.`src_app_event_all_1h`.`event_name`, `src`.`src_app_event_all_1h`.`event_extra`, hours_add(`src`.`src_app_event_all_1h`.`event_time`, 8) AS `hours_add(event_time, 8)`, `src`.`src_app_event_all_1h`.`uid` AS `user_id`, CASE (lower(`src`.`src_app_event_all_1h`.`system_name`)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 WHEN 'androidTv' THEN 6 ELSE 0 END AS `platform`, `src`.`src_app_event_all_1h`.`language` AS `sys_language`, `src`.`src_app_event_all_1h`.`os_version`, `src`.`src_app_event_all_1h`.`device_id`, `src`.`src_app_event_all_1h`.`app_version`, `src`.`src_app_event_all_1h`.`app_language`, `src`.`src_app_event_all_1h`.`ip_address`, `src`.`src_app_event_all_1h`.`country_code`, `src`.`src_app_event_all_1h`.`model`, hours_add(`src`.`src_app_event_all_1h`.`server_time`, 8) AS `hours_add(server_time, 8)`, hours_add(`src`.`src_app_event_all_1h`.`localtime`, 8) AS `hours_add(localtime, 8)`, hours_add(`src`.`src_app_event_all_1h`.`checktime`, 8) AS `hours_add(checktime, 8)`, `src`.`src_app_event_all_1h`.`session_id`, `src`.`src_app_event_all_1h`.`os`, `src`.`src_app_event_all_1h`.`device_model`, `src`.`src_app_event_all_1h`.`os_language`, `src`.`src_app_event_all_1h`.`product_type`
FROM `src`.`src_app_event_all_1h`
WHERE `src`.`src_app_event_all_1h`.`day` >= '2025-10-14';
