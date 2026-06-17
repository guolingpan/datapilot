CREATE VIEW `dim`.`dim_bs_app_report_view`
(
  `id`,
  `dt` COMMENT "日期",
  `ua` COMMENT "ua 头",
  `platform` COMMENT "1 安卓2ios",
  `create_time` COMMENT "点击时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `device_id` COMMENT "安卓:deviceId ,iOS:idfa",
  `manufacturer` COMMENT "操作系统生产厂商",
  `system_name` COMMENT "操作系统名",
  `user_id` COMMENT "用户id。user表主键",
  `idfa` COMMENT "Idea",
  `gaid` COMMENT "安卓gaid",
  `namespace` COMMENT "app包名",
  `locale` COMMENT "操作系统语言",
  `app_version` COMMENT "app版本号",
  `name` COMMENT "应用名",
  `build_value` COMMENT "应用构建号",
  `naturally_install` COMMENT "是否自然安装1是2否",
  `trace_id` COMMENT "请求id",
  `system_version` COMMENT "系统版本号"
) AS
SELECT `ods`.`ods_bs_app_report`.`id`, `ods`.`ods_bs_app_report`.`dt`, `ods`.`ods_bs_app_report`.`ua`, `ods`.`ods_bs_app_report`.`platform`, hours_add(`ods`.`ods_bs_app_report`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_app_report`.`update_by`, hours_add(`ods`.`ods_bs_app_report`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_app_report`.`device_id`, `ods`.`ods_bs_app_report`.`manufacturer`, `ods`.`ods_bs_app_report`.`system_name`, `ods`.`ods_bs_app_report`.`uid` AS `user_id`, `ods`.`ods_bs_app_report`.`idfa`, `ods`.`ods_bs_app_report`.`gaid`, `ods`.`ods_bs_app_report`.`namespace`, `ods`.`ods_bs_app_report`.`locale`, `ods`.`ods_bs_app_report`.`app_version`, `ods`.`ods_bs_app_report`.`name`, `ods`.`ods_bs_app_report`.`build_value`, `ods`.`ods_bs_app_report`.`naturally_install`, `ods`.`ods_bs_app_report`.`trace_id`, `ods`.`ods_bs_app_report`.`system_version`
FROM `ods`.`ods_bs_app_report`;
