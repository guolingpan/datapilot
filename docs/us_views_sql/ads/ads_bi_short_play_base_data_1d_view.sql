CREATE VIEW `ads`.`ads_bi_short_play_base_data_1d_view`
(
  `dt` COMMENT "日期(事件时间）",
  `user_type` COMMENT "1：归因用户,2:非归因用户（自然用户）",
  `channel` COMMENT "媒体平台",
  `country_code` COMMENT "国家代码",
  `short_play_code` COMMENT "短剧Id",
  `short_play_name` COMMENT "短剧名称",
  `short_play_name_alias` COMMENT "短剧名称（别名）",
  `language_code` COMMENT "短剧语言",
  `total_episodes` COMMENT "总集数",
  `release_time` COMMENT "发布时间-上架",
  `short_play_type` COMMENT "短剧类型 1-自制剧 2-解说剧 3-配音翻译剧 ,4-字幕翻译剧，5-版权剧,6-测试剧，7-AI翻译剧，8-自制翻译剧",
  `content_type` COMMENT "内容类型 1-女频，2-男频，3-全频",
  `iap_amt` COMMENT "内购",
  `sub_amt` COMMENT "订阅",
  `ad_amt` COMMENT "广告",
  `total_amt` COMMENT "总收入",
  `cost_amt` COMMENT "投放消耗"
) AS
SELECT `ads`.`ads_bi_short_play_base_data_1d`.`dt`, `ads`.`ads_bi_short_play_base_data_1d`.`user_type`, `ads`.`ads_bi_short_play_base_data_1d`.`channel`, `ads`.`ads_bi_short_play_base_data_1d`.`country_code`, `ads`.`ads_bi_short_play_base_data_1d`.`short_play_code`, `ads`.`ads_bi_short_play_base_data_1d`.`short_play_name`, `ads`.`ads_bi_short_play_base_data_1d`.`short_play_name_alias`, `ads`.`ads_bi_short_play_base_data_1d`.`language_code`, `ads`.`ads_bi_short_play_base_data_1d`.`total_episodes`, `ads`.`ads_bi_short_play_base_data_1d`.`release_time`, `ads`.`ads_bi_short_play_base_data_1d`.`short_play_type`, `ads`.`ads_bi_short_play_base_data_1d`.`content_type`, `ads`.`ads_bi_short_play_base_data_1d`.`iap_amt`, `ads`.`ads_bi_short_play_base_data_1d`.`sub_amt`, `ads`.`ads_bi_short_play_base_data_1d`.`ad_amt`, `ads`.`ads_bi_short_play_base_data_1d`.`total_amt`, `ads`.`ads_bi_short_play_base_data_1d`.`cost_amt`
FROM `ads`.`ads_bi_short_play_base_data_1d`;
