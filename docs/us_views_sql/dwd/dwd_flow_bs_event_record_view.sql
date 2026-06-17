CREATE VIEW `dwd`.`dwd_flow_bs_event_record_view`
(
  `dt` COMMENT "分区",
  `user_id` COMMENT "用户id",
  `event_name` COMMENT "事件类型",
  `event_extra` COMMENT "事件内容",
  `create_time` COMMENT "创建时间",
  `event_date` COMMENT "事件日期"
) AS
SELECT `ods`.`ods_bs_event_record`.`dt`, `ods`.`ods_bs_event_record`.`user_id`, `ods`.`ods_bs_event_record`.`event_name`, `ods`.`ods_bs_event_record`.`event_extra`, hours_add(`ods`.`ods_bs_event_record`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_event_record`.`event_date`
FROM `ods`.`ods_bs_event_record`;
