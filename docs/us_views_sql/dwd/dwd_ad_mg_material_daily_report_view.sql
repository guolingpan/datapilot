CREATE VIEW `dwd`.`dwd_ad_mg_material_daily_report_view`
(
  `id` COMMENT "主键ID",
  `start_time_day` COMMENT "日期",
  `video_id` COMMENT "视频id",
  `ad_channel` COMMENT "广告渠道 1 tiktok,2 facebook",
  `material_id` COMMENT "素材id",
  `media_material_id` COMMENT "媒体侧素材id",
  `campaign_id` COMMENT "推广系列Id",
  `campaign_name` COMMENT "推广系列名称",
  `ad_id` COMMENT "广告Id",
  `optimizer` COMMENT "优化师",
  `spend` COMMENT "总消耗",
  `cpc` COMMENT "cpc 每次点击平均花费金额，以美元计",
  `cpm` COMMENT "cpm 每千次展示的费用",
  `impressions` COMMENT "展示数",
  `clicks` COMMENT "点击量",
  `ctr` COMMENT "ctr 点击量/ 展示次数",
  `ads_num` COMMENT "绑定广告数",
  `registration` COMMENT "去重后的用户在app中注册并归因到您的广告的次数",
  `app_install` COMMENT "用户在app中激活并归因到您的广告的次数（计数结果基于展示时间点统计。）",
  `real_time_app_install` COMMENT "用户在app中激活并归因到您的广告的次数（计数结果基于转化事件发生的时间统计）",
  `conversion` COMMENT "转化数",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `ad_user_id` COMMENT "广告账号id"
) AS
SELECT `ods`.`ods_mg_material_daily_report`.`id`, `ods`.`ods_mg_material_daily_report`.`start_time_day`, `ods`.`ods_mg_material_daily_report`.`video_id`, `ods`.`ods_mg_material_daily_report`.`ad_channel`, `ods`.`ods_mg_material_daily_report`.`material_id`, `ods`.`ods_mg_material_daily_report`.`media_material_id`, `ods`.`ods_mg_material_daily_report`.`campaign_id`, `ods`.`ods_mg_material_daily_report`.`campaign_name`, `ods`.`ods_mg_material_daily_report`.`ad_id`, `ods`.`ods_mg_material_daily_report`.`optimizer`, `ods`.`ods_mg_material_daily_report`.`spend`, `ods`.`ods_mg_material_daily_report`.`cpc`, `ods`.`ods_mg_material_daily_report`.`cpm`, `ods`.`ods_mg_material_daily_report`.`impressions`, `ods`.`ods_mg_material_daily_report`.`clicks`, `ods`.`ods_mg_material_daily_report`.`ctr`, `ods`.`ods_mg_material_daily_report`.`ads_num`, `ods`.`ods_mg_material_daily_report`.`registration`, `ods`.`ods_mg_material_daily_report`.`app_install`, `ods`.`ods_mg_material_daily_report`.`real_time_app_install`, `ods`.`ods_mg_material_daily_report`.`conversion`, hours_add(`ods`.`ods_mg_material_daily_report`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_material_daily_report`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_material_daily_report`.`ad_user_id`
FROM `ods`.`ods_mg_material_daily_report`;
