CREATE VIEW `dwd`.`dwd_ad_mg_ad_daily_report_hourly_view`
(
  `dt` COMMENT "日期 utc8",
  `hours` COMMENT "小时",
  `country_code` COMMENT "投放国家",
  `campaign_id` COMMENT "推广系列Id",
  `id` COMMENT "主键ID",
  `campaign_name` COMMENT "推广系列名称",
  `campaign_budget` COMMENT "推广系列预算",
  `spend` COMMENT "总消耗",
  `cpc` COMMENT "cpc 每次点击平均花费金额，以美元计",
  `cpm` COMMENT "cpm",
  `impressions` COMMENT "展示数",
  `clicks` COMMENT "点击量",
  `ctr` COMMENT "ctr 点击量 / 展示次数",
  `currency` COMMENT "货币",
  `reach` COMMENT "到达次数",
  `create_time` COMMENT "创建时间utc8,基本没用",
  `update_time` COMMENT "更新时间utc8，基本没用",
  `account_id` COMMENT "账号"
) AS
SELECT `ods`.`ods_mg_ad_daily_report_hourly`.`stat_time_day` AS `dt`, `ods`.`ods_mg_ad_daily_report_hourly`.`stat_time_hour` AS `hours`, `ods`.`ods_mg_ad_daily_report_hourly`.`country_code`, `ods`.`ods_mg_ad_daily_report_hourly`.`campaign_id`, `ods`.`ods_mg_ad_daily_report_hourly`.`id`, `ods`.`ods_mg_ad_daily_report_hourly`.`campaign_name`, `ods`.`ods_mg_ad_daily_report_hourly`.`campaign_budget`, `ods`.`ods_mg_ad_daily_report_hourly`.`spend`, `ods`.`ods_mg_ad_daily_report_hourly`.`cpc`, `ods`.`ods_mg_ad_daily_report_hourly`.`cpm`, `ods`.`ods_mg_ad_daily_report_hourly`.`impressions`, `ods`.`ods_mg_ad_daily_report_hourly`.`clicks`, `ods`.`ods_mg_ad_daily_report_hourly`.`ctr`, `ods`.`ods_mg_ad_daily_report_hourly`.`currency`, `ods`.`ods_mg_ad_daily_report_hourly`.`reach`, hours_add(`ods`.`ods_mg_ad_daily_report_hourly`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_ad_daily_report_hourly`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_ad_daily_report_hourly`.`account_id`
FROM `ods`.`ods_mg_ad_daily_report_hourly`
WHERE `ods`.`ods_mg_ad_daily_report_hourly`.`stat_time_hour` > 0;
