CREATE VIEW `dwd`.`dwd_flow_server_event_view`
(
  `dt` COMMENT "日期，北京时间",
  `event_id` COMMENT "事件id",
  `event_name` COMMENT "事件名称",
  `user_id` COMMENT "用户ID",
  `event_extra` COMMENT "事件参数，json格式字符串",
  `event_date` COMMENT "事件日期，格式化为yyyy-MM-dd",
  `event_time` COMMENT "事件时间（UTC+8）",
  `create_time` COMMENT "创建时间（UTC+8）"
) AS
SELECT `src`.`src_server_event`.`day` AS `dt`, `src`.`src_server_event`.`event_id`, `src`.`src_server_event`.`event_name`, `src`.`src_server_event`.`user_id`, `src`.`src_server_event`.`event_extra`, `src`.`src_server_event`.`event_date`, hours_add(`src`.`src_server_event`.`event_time`, 8) AS `event_time`, hours_add(`src`.`src_server_event`.`create_time`, 8) AS `create_time`
FROM `src`.`src_server_event`;
