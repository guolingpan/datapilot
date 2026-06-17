CREATE VIEW `dwd`.`dwd_ad_mg_ad_daily_report_view`
(
  `dt` COMMENT "stat_time_day 日期字段utc8，主要统计字段",
  `id` COMMENT "主键ID",
  `country_code` COMMENT "投放国家",
  `campaign_id` COMMENT "推广系列Id",
  `campaign_name` COMMENT "推广系列名称",
  `campaign_budget` COMMENT "推广系列预算",
  `spend` COMMENT "总消耗",
  `cpc` COMMENT "cpc 每次点击平均花费金额，以美元计",
  `cpm` COMMENT "cpm",
  `impressions` COMMENT "展示数",
  `gross_impressions` COMMENT "总展示数（包括无效展示）",
  `clicks` COMMENT "点击量",
  `ctr` COMMENT "ctr 点击量 / 展示次数",
  `reach` COMMENT "总覆盖人数",
  `cost_per_1000_reached` COMMENT "覆盖千人成本",
  `currency` COMMENT "货币",
  `video_play_actions` COMMENT "播放次数",
  `video_watched_2s` COMMENT "播放2s次数",
  `video_watched_6s` COMMENT "播放6s次数",
  `average_video_play` COMMENT "平均视频播放时长",
  `average_video_play_per_user` COMMENT "平均每人播放时长",
  `video_views_p25` COMMENT "播放25%次数",
  `video_views_p50` COMMENT "播放50%次数",
  `video_views_p75` COMMENT "播放75%次数",
  `video_views_p100` COMMENT "播放100%次数",
  `engaged_view` COMMENT "观看6秒次数（专注观看）",
  `engaged_view_15s` COMMENT "观看15秒次数（专注观看）",
  `create_time` COMMENT "创建时间utc8,拉取数据时间",
  `update_time` COMMENT "更新时间utc8"
) AS
SELECT `ods`.`ods_mg_ad_daily_report`.`stat_time_day` AS `dt`, `ods`.`ods_mg_ad_daily_report`.`id`, `ods`.`ods_mg_ad_daily_report`.`country_code`, `ods`.`ods_mg_ad_daily_report`.`campaign_id`, `ods`.`ods_mg_ad_daily_report`.`campaign_name`, `ods`.`ods_mg_ad_daily_report`.`campaign_budget`, `ods`.`ods_mg_ad_daily_report`.`spend`, `ods`.`ods_mg_ad_daily_report`.`cpc`, `ods`.`ods_mg_ad_daily_report`.`cpm`, `ods`.`ods_mg_ad_daily_report`.`impressions`, `ods`.`ods_mg_ad_daily_report`.`gross_impressions`, `ods`.`ods_mg_ad_daily_report`.`clicks`, `ods`.`ods_mg_ad_daily_report`.`ctr`, `ods`.`ods_mg_ad_daily_report`.`reach`, `ods`.`ods_mg_ad_daily_report`.`cost_per_1000_reached`, `ods`.`ods_mg_ad_daily_report`.`currency`, `ods`.`ods_mg_ad_daily_report`.`video_play_actions`, `ods`.`ods_mg_ad_daily_report`.`video_watched_2s`, `ods`.`ods_mg_ad_daily_report`.`video_watched_6s`, `ods`.`ods_mg_ad_daily_report`.`average_video_play`, `ods`.`ods_mg_ad_daily_report`.`average_video_play_per_user`, `ods`.`ods_mg_ad_daily_report`.`video_views_p25`, `ods`.`ods_mg_ad_daily_report`.`video_views_p50`, `ods`.`ods_mg_ad_daily_report`.`video_views_p75`, `ods`.`ods_mg_ad_daily_report`.`video_views_p100`, `ods`.`ods_mg_ad_daily_report`.`engaged_view`, `ods`.`ods_mg_ad_daily_report`.`engaged_view_15s`, hours_add(`ods`.`ods_mg_ad_daily_report`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_ad_daily_report`.`update_time`, 8) AS `update_time`
FROM `ods`.`ods_mg_ad_daily_report`;
