-- ============================================================
-- StarRocks 实时集群 视图血缘 SQL
-- 用途: 手动维护后执行 seed_view_lineage.py --file 更新血缘库
-- 格式: CREATE VIEW `schema`.`view_name` (col COMMENT ...) AS SELECT ...
-- ============================================================

-- ── ads.ads_bi_active_retention_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_active_retention_view`
(
  `dt` COMMENT "日期",
  `platform` COMMENT "平台",
  `country_code` COMMENT "国家",
  `channel` COMMENT "渠道",
  `app_version` COMMENT "版本",
  `app_language` COMMENT "语言",
  `new_user_cnt` COMMENT "新增用户数",
  `retention_1d` COMMENT "1日留存",
  `retention_2d` COMMENT "2日留存",
  `retention_3d` COMMENT "3日留存",
  `retention_4d` COMMENT "4日留存",
  `retention_5d` COMMENT "5日留存",
  `retention_6d` COMMENT "6日留存",
  `retention_7d` COMMENT "7日留存",
  `retention_8d` COMMENT "8日留存",
  `retention_9d` COMMENT "9日留存",
  `retention_10d` COMMENT "10日留存",
  `retention_11d` COMMENT "11日留存",
  `retention_12d` COMMENT "12日留存",
  `retention_13d` COMMENT "13日留存",
  `retention_14d` COMMENT "14日留存",
  `retention_15d` COMMENT "15日留存",
  `retention_30d` COMMENT "30日留存",
  `retention_45d` COMMENT "45日留存",
  `retention_60d` COMMENT "60日留存",
  `retention_90d` COMMENT "90日留存",
  `retention_120d` COMMENT "120日留存",
  `retention_150d` COMMENT "150日留存",
  `retention_180d` COMMENT "180日留存",
  `retention_360d` COMMENT "360日留存"
) AS
SELECT `t1`.`dt`, `t1`.`platform`, `t1`.`country_code`, `t1`.`channel`, `t1`.`app_version`, `t1`.`app_language`, `t1`.`new_user_cnt`, if((datediff(now(), `t1`.`dt`)) > 1, ifnull(`t1`.`retention_1d`, 0), '-') AS `retention_1d`, if((datediff(now(), `t1`.`dt`)) > 2, ifnull(`t1`.`retention_2d`, 0), '-') AS `retention_2d`, if((datediff(now(), `t1`.`dt`)) > 3, ifnull(`t1`.`retention_3d`, 0), '-') AS `retention_3d`, if((datediff(now(), `t1`.`dt`)) > 4, ifnull(`t1`.`retention_4d`, 0), '-') AS `retention_4d`, if((datediff(now(), `t1`.`dt`)) > 5, ifnull(`t1`.`retention_5d`, 0), '-') AS `retention_5d`, if((datediff(now(), `t1`.`dt`)) > 6, ifnull(`t1`.`retention_6d`, 0), '-') AS `retention_6d`, if((datediff(now(), `t1`.`dt`)) > 7, ifnull(`t1`.`retention_7d`, 0), '-') AS `retention_7d`, if((datediff(now(), `t1`.`dt`)) > 8, ifnull(`t1`.`retention_8d`, 0), '-') AS `retention_8d`, if((datediff(now(), `t1`.`dt`)) > 9, ifnull(`t1`.`retention_9d`, 0), '-') AS `retention_9d`, if((datediff(now(), `t1`.`dt`)) > 10, ifnull(`t1`.`retention_10d`, 0), '-') AS `retention_10d`, if((datediff(now(), `t1`.`dt`)) > 11, ifnull(`t1`.`retention_11d`, 0), '-') AS `retention_11d`, if((datediff(now(), `t1`.`dt`)) > 12, ifnull(`t1`.`retention_12d`, 0), '-') AS `retention_12d`, if((datediff(now(), `t1`.`dt`)) > 13, ifnull(`t1`.`retention_13d`, 0), '-') AS `retention_13d`, if((datediff(now(), `t1`.`dt`)) > 14, ifnull(`t1`.`retention_14d`, 0), '-') AS `retention_14d`, if((datediff(now(), `t1`.`dt`)) > 15, ifnull(`t1`.`retention_15d`, 0), '-') AS `retention_15d`, if((datediff(now(), `t1`.`dt`)) > 30, ifnull(`t1`.`retention_30d`, 0), '-') AS `retention_30d`, if((datediff(now(), `t1`.`dt`)) > 45, ifnull(`t1`.`retention_45d`, 0), '-') AS `retention_45d`, if((datediff(now(), `t1`.`dt`)) > 60, ifnull(`t1`.`retention_60d`, 0), '-') AS `retention_60d`, if((datediff(now(), `t1`.`dt`)) > 90, ifnull(`t1`.`retention_90d`, 0), '-') AS `retention_90d`, if((datediff(now(), `t1`.`dt`)) > 120, ifnull(`t1`.`retention_120d`, 0), '-') AS `retention_120d`, if((datediff(now(), `t1`.`dt`)) > 150, ifnull(`t1`.`retention_150d`, 0), '-') AS `retention_150d`, if((datediff(now(), `t1`.`dt`)) > 180, ifnull(`t1`.`retention_180d`, 0), '-') AS `retention_180d`, if((datediff(now(), `t1`.`dt`)) > 360, ifnull(`t1`.`retention_360d`, 0), '-') AS `retention_360d`
FROM (SELECT `ads`.`ads_user_active_retention_1d`.`dt`, `ads`.`ads_user_active_retention_1d`.`platform`, `ads`.`ads_user_active_retention_1d`.`country_code`, `ads`.`ads_user_active_retention_1d`.`channel`, `ads`.`ads_user_active_retention_1d`.`app_version`, `ads`.`ads_user_active_retention_1d`.`app_language`, bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`) AS `new_user_cnt`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 1, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_1d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 2, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_2d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 3, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_3d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 4, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_4d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 5, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_5d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 6, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_6d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 7, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_7d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 8, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_8d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 9, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_9d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 10, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_10d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 11, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_11d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 12, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_12d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 13, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_13d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 14, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_14d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 15, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_15d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 30, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_30d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 45, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_45d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 60, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_60d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 90, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_90d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 120, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_120d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 150, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_150d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 180, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_180d`, (bitmap_union_count(if(`ads`.`ads_user_active_retention_1d`.`retention_day` = 360, `ads`.`ads_user_active_retention_1d`.`retention_user_cnt`, NULL))) / (bitmap_union_count(`ads`.`ads_user_active_retention_1d`.`new_user_cnt`)) AS `retention_360d`
FROM `ads`.`ads_user_active_retention_1d`
GROUP BY 1, 2, 3, 4, 5, 6) `t1`;

-- ── ads.ads_bi_financial_data_1m_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_financial_data_1m_view`
(
  `月份`,
  `平台`,
  `金币业务充值数量`,
  `金币业务充值金额`,
  `金币业务通道费`,
  `金币业务消耗数量`,
  `金币业务消耗金额`,
  `订阅1周充值金额`,
  `订阅1个月充值金额`,
  `订阅3个月充值金额`,
  `订阅6个月充值金额`,
  `订阅12个月充值金额`,
  `订阅通道费`,
  `充值合计金额`,
  `通道费合计金额`
) AS
SELECT `ord_pay`.`dt` AS `月份`, CASE WHEN (`ord_pay`.`platform` = 1) THEN 'android' WHEN (`ord_pay`.`platform` = 2) THEN 'ios' END AS `平台`, `coin`.`金币业务充值数量`, round(`ord_pay`.`金币业务充值金额`, 2) AS `round(ord_pay.金币业务充值金额, 2)`, round(`ord_pay`.`金币业务通道费`, 2) AS `round(ord_pay.金币业务通道费, 2)`, `coin`.`金币业务消耗数量`, round(`coin`.`金币业务消耗金额`, 2) AS `round(coin.金币业务消耗金额, 2)`, round(`sub`.`订阅1周充值金额`, 2) AS `round(sub.订阅1周充值金额, 2)`, round(`sub`.`订阅1个月充值金额`, 2) AS `round(sub.订阅1个月充值金额, 2)`, round(`sub`.`订阅3个月充值金额`, 2) AS `round(sub.订阅3个月充值金额, 2)`, round(`sub`.`订阅6个月充值金额`, 2) AS `round(sub.订阅6个月充值金额, 2)`, round(`sub`.`订阅12个月充值金额`, 2) AS `round(sub.订阅12个月充值金额, 2)`, round(`sub`.`订阅通道费`, 2) AS `round(sub.订阅通道费, 2)`, round(`ord_pay`.`金币业务充值金额` + `sub`.`订阅金额`, 2) AS `充值合计金额`, round(`ord_pay`.`金币业务通道费` + `sub`.`订阅通道费`, 2) AS `通道费合计金额`
FROM (SELECT date_format(`dwm`.`dwm_trade_user_order_1d`.`dt`, '%Y%m') AS `dt`, `dwm`.`dwm_trade_user_order_1d`.`platform`, sum(`dwm`.`dwm_trade_user_order_1d`.`pay_amt`) AS `金币业务充值金额`, (sum(`dwm`.`dwm_trade_user_order_1d`.`pay_amt`)) - (sum(`dwm`.`dwm_trade_user_order_1d`.`pay_net_amt`)) AS `金币业务通道费`
FROM `dwm`.`dwm_trade_user_order_1d`
WHERE (`dwm`.`dwm_trade_user_order_1d`.`dt` >= '2025-04-19') AND (`dwm`.`dwm_trade_user_order_1d`.`order_status` IN (2, 5))
GROUP BY 1, 2) `ord_pay` LEFT OUTER JOIN (SELECT date_format(`dwd`.`a`.`create_time`, '%Y%m') AS `dt`, `dim`.`b`.`platform`, sum(if(`dwd`.`a`.`source` IN (3, 23), `dwd`.`a`.`bonus`, 0)) AS `金币业务充值数量`, sum(if(`dwd`.`a`.`source` = 11, `dwd`.`a`.`bonus`, 0)) AS `金币业务消耗数量`, (sum(if(`dwd`.`a`.`source` = 11, `dwd`.`a`.`bonus`, 0))) / 100 AS `金币业务消耗金额`
FROM `dwd`.`dwd_grant_bs_bonus_record_view` AS `a` LEFT OUTER JOIN `dim`.`dim_user_account_view` AS `b` ON `dwd`.`a`.`user_id` = `dim`.`b`.`user_id`
WHERE ((`dwd`.`a`.`create_time` >= '2025-04-19') AND (`dwd`.`a`.`source` IN (3, 23, 11))) AND (`dwd`.`a`.`gold_type` = 1)
GROUP BY 1, 2) `coin` ON (`ord_pay`.`dt` = `coin`.`dt`) AND (`ord_pay`.`platform` = `coin`.`platform`) LEFT OUTER JOIN (SELECT date_format(`dwm`.`a`.`dt`, '%Y%m') AS `dt`, `dwm`.`a`.`platform`, sum(if(`dim`.`b`.`duration` = 7, `dwm`.`a`.`pay_amt`, 0)) AS `订阅1周充值金额`, sum(if(`dim`.`b`.`duration` = 31, `dwm`.`a`.`pay_amt`, 0)) AS `订阅1个月充值金额`, 0 AS `订阅3个月充值金额`, 0 AS `订阅6个月充值金额`, sum(if(`dim`.`b`.`duration` = 365, `dwm`.`a`.`pay_amt`, 0)) AS `订阅12个月充值金额`, (sum(`dwm`.`a`.`pay_amt`)) - (sum(`dwm`.`a`.`pay_net_amt`)) AS `订阅通道费`, sum(`dwm`.`a`.`pay_amt`) AS `订阅金额`
FROM `dwm`.`dwm_trade_user_subscribe_1d` AS `a` LEFT OUTER JOIN `dim`.`dim_sub_product_info_view` AS `b` ON `dwm`.`a`.`product_id` = `dim`.`b`.`product_id`
WHERE (`dwm`.`a`.`dt` >= '2025-04-19') AND (`dwm`.`a`.`status` IN (1, 2, 5))
GROUP BY 1, 2) `sub` ON (`ord_pay`.`dt` = `sub`.`dt`) AND (`ord_pay`.`platform` = `sub`.`platform`);

-- ── ads.ads_bi_pay_success_cnt_1d_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_pay_success_cnt_1d_view`
(
  `dt`,
  `pay_success_cnt`
) AS
SELECT `dwd`.`dwd_flow_app_event_all_view`.`dt`, count(DISTINCT `dwd`.`dwd_flow_app_event_all_view`.`event_id`) AS `pay_success_cnt`
FROM `dwd`.`dwd_flow_app_event_all_view`
WHERE `dwd`.`dwd_flow_app_event_all_view`.`event_name` IN ('pay_success')
GROUP BY `dwd`.`dwd_flow_app_event_all_view`.`dt`;

-- ── ads.ads_bi_short_play_base_data_1d_view ──────────────────────────────────────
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

-- ── ads.ads_bi_short_play_campaign_v5_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_short_play_campaign_v5_view`
(
  `dt` COMMENT "日期",
  `flag` COMMENT "数据标识, 1 归因用户数据, 2自然用户数据",
  `campaign_id` COMMENT "推广系列Id",
  `short_play_code` COMMENT "短剧code",
  `update_time` COMMENT "数据更新时间",
  `spend` COMMENT "总消耗",
  `spend_net` COMMENT "净消耗",
  `impressions`,
  `clicks`,
  `new_user_count` COMMENT "新增用户数",
  `pay_user_count` COMMENT "充值用户数",
  `new_user_income` COMMENT "新用户收入",
  `new_user_income_fix` COMMENT "新用户收入（修正后）",
  `all_pay` COMMENT "内购总收入",
  `all_ad_income` COMMENT "广告总收入",
  `all_ad_income_fix` COMMENT "广告总收入（修正后）",
  `new_user_pay_count` COMMENT "新增充值用户数",
  `new_user_order_count` COMMENT "新增内购用户数",
  `new_user_pay` COMMENT "新用户内购收入",
  `new_ad_income` COMMENT "新用户广告收入",
  `new_ad_income_fix` COMMENT "新用户广告收入（修正后）",
  `pv` COMMENT "落地页PV",
  `button_clicks` COMMENT "按钮点击次数",
  `all_income` COMMENT "总收入",
  `all_income_fix` COMMENT "总收入（修正后）",
  `all_order` COMMENT "内购收入",
  `all_subscription` COMMENT "订阅收入",
  `all_subscription_net` COMMENT "订阅净收入",
  `new_user_subscription` COMMENT "新用户订阅收入",
  `new_user_subscription_net` COMMENT "新用户订阅净收入",
  `new_user_order` COMMENT "新用户内购收入",
  `subscription_user_count` COMMENT "订阅用户数",
  `new_user_subscription_count` COMMENT "新增用订阅户数",
  `subscription_refund_count` COMMENT "退订人数",
  `new_user_subscription_refund_count` COMMENT "新用户退订人数",
  `pay_net_amt` COMMENT "内购净收入",
  `new_user_pay_net_amt` COMMENT "日新增用户的内购净收入"
) AS
SELECT `ads`.`report`.`dt`, 1 AS `flag`, `ads`.`report`.`campaign_id`, NULL AS `short_play_id`, max(`ads`.`report`.`update_time`) AS `update_time`, sum(`ads`.`report`.`spend`) AS `spend`, sum(`ads`.`report`.`spend_net`) AS `spend_net`, sum(`ads`.`report`.`impressions`) AS `impressions`, sum(`ads`.`report`.`clicks`) AS `clicks`, sum(`ads`.`report`.`new_user_count`) AS `new_user_count`, sum(`ads`.`report`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`report`.`new_user_income`) AS `new_user_income`, sum(`ads`.`report`.`new_user_income_fix`) AS `new_user_income_fix`, sum(`ads`.`report`.`all_pay`) AS `all_pay`, sum(`ads`.`report`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`report`.`all_ad_income_fix`) AS `all_ad_income_fix`, sum(`ads`.`report`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`report`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`report`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`report`.`new_ad_income`) AS `new_ad_income`, sum(`ads`.`report`.`new_ad_income_fix`) AS `new_ad_income_fix`, sum(`ads`.`report`.`pv`) AS `pv`, sum(`ads`.`report`.`button_clicks`) AS `button_clicks`, sum(`ads`.`report`.`all_income`) AS `all_income`, sum(`ads`.`report`.`all_income_fix`) AS `all_income_fix`, sum(`ads`.`report`.`all_order`) AS `all_order`, sum(`ads`.`report`.`all_subscription`) AS `all_subscription`, sum(`ads`.`report`.`all_subscription_net`) AS `all_subscription_net`, sum(`ads`.`report`.`new_user_subscription`) AS `new_user_subscription`, sum(`ads`.`report`.`new_user_subscription_net`) AS `new_user_subscription_net`, sum(`ads`.`report`.`new_user_order`) AS `new_user_order`, sum(`ads`.`report`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`report`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`report`.`subscription_refund_count`) AS `subscription_refund_count`, sum(`ads`.`report`.`new_user_subscription_refund_count`) AS `new_user_subscription_refund_count`, sum(`ads`.`report`.`pay_net_amt`) AS `pay_net_amt`, sum(`ads`.`report`.`new_user_pay_net_amt`) AS `new_user_pay_net_amt`
FROM `ads`.`ads_bs_day_report_v5` AS `report`
GROUP BY 1, 2, 3, 4 UNION ALL SELECT `ads`.`report`.`dt`, 2 AS `flag`, NULL AS `campaign_id`, `dim`.`hsp`.`short_play_code`, max(`ads`.`report`.`update_time`) AS `update_time`, NULL AS `spend`, NULL AS `spend_net`, NULL AS `impressions`, NULL AS `clicks`, sum(`ads`.`report`.`new_user_count`) AS `new_user_count`, sum(`ads`.`report`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`report`.`new_user_income`) AS `new_user_income`, sum(`ads`.`report`.`new_user_income_fix`) AS `new_user_income_fix`, sum(`ads`.`report`.`all_pay`) AS `all_pay`, sum(`ads`.`report`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`report`.`all_ad_income_fix`) AS `all_ad_income_fix`, sum(`ads`.`report`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`report`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`report`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`report`.`new_ad_income`) AS `new_ad_income`, sum(`ads`.`report`.`new_ad_income_fix`) AS `new_ad_income_fix`, NULL AS `pv`, NULL AS `button_clicks`, sum(`ads`.`report`.`all_income`) AS `all_income`, sum(`ads`.`report`.`all_income_fix`) AS `all_income_fix`, sum(`ads`.`report`.`all_order`) AS `all_order`, sum(`ads`.`report`.`all_subscription`) AS `all_subscription`, NULL AS `all_subscription_net`, sum(`ads`.`report`.`new_user_subscription`) AS `new_user_subscription`, NULL AS `new_user_subscription_net`, sum(`ads`.`report`.`new_user_order`) AS `new_user_order`, sum(`ads`.`report`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`report`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`report`.`subscription_refund_count`) AS `subscription_refund_count`, sum(`ads`.`report`.`new_user_subscription_refund_count`) AS `new_user_subscription_refund_count`, NULL AS `pay_net_amt`, NULL AS `new_user_pay_net_amt`
FROM `ads`.`ads_bs_natural_user_short_play_stats_v5` AS `report` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `hsp` ON `ads`.`report`.`short_play_id` = `dim`.`hsp`.`short_play_id`
GROUP BY 1, 2, 3, 4;

-- ── ads.ads_bi_short_play_content_retention_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_short_play_content_retention_view`
(
  `dt`,
  `short_play_code`,
  `cost_amt`,
  `play_unt`,
  `unlock_unt`,
  `eff_watch_unt`,
  `eff_watch_unt1`,
  `eff_watch_unt2`,
  `eff_watch_unt10`,
  `eff_watch_unt20`,
  `eff_watch_unt30`,
  `eff_watch_unt40`,
  `eff_watch_unt50`,
  `eff_watch_unt60`,
  `eff_watch_unt70`,
  `eff_watch_unt80`,
  `eff_watch_unt90`,
  `eff_watch_unt100`,
  `eff_watch_unt101`,
  `eff_watch_unt1_l15`,
  `finish_play_unt`,
  `etl_time`,
  `origin_release_time`,
  `short_play_name`,
  `short_play_name_alias`,
  `language_name`,
  `short_play_type`,
  `short_play_business`,
  `short_play_screenwriter`,
  `short_play_chief_editor_of`,
  `short_play_chief_editor_of_z`,
  `short_play_content_team`,
  `total_episodes`
) AS
SELECT `ads`.`a`.`dt`, `ads`.`a`.`short_play_code`, `ads`.`a`.`cost_amt`, `ads`.`a`.`play_unt`, `ads`.`a`.`unlock_unt`, `ads`.`a`.`eff_watch_unt`, `ads`.`a`.`eff_watch_unt1`, `ads`.`a`.`eff_watch_unt2`, `ads`.`a`.`eff_watch_unt10`, `ads`.`a`.`eff_watch_unt20`, `ads`.`a`.`eff_watch_unt30`, `ads`.`a`.`eff_watch_unt40`, `ads`.`a`.`eff_watch_unt50`, `ads`.`a`.`eff_watch_unt60`, `ads`.`a`.`eff_watch_unt70`, `ads`.`a`.`eff_watch_unt80`, `ads`.`a`.`eff_watch_unt90`, `ads`.`a`.`eff_watch_unt100`, `ads`.`a`.`eff_watch_unt101`, `ads`.`a`.`eff_watch_unt1_l15`, `ads`.`a`.`finish_play_unt`, `ads`.`a`.`etl_time`, `dim`.`b`.`origin_release_time`, `dim`.`b`.`short_play_name`, `dim`.`b`.`short_play_name_alias`, `dim`.`b`.`language_name`, `dim`.`b`.`short_play_type`, `dim`.`b`.`short_play_business`, `dim`.`b`.`short_play_screenwriter`, `dim`.`b`.`short_play_chief_editor_of`, `dim`.`b`.`short_play_chief_editor_of_z`, `dim`.`b`.`short_play_content_team`, `dim`.`b`.`total_episodes`
FROM `ads`.`ads_bi_short_play_content_retention_1d` AS `a` LEFT OUTER JOIN `dim`.`dim_short_play_info_view` AS `b` ON `ads`.`a`.`short_play_code` = `dim`.`b`.`short_play_code`;

-- ── ads.ads_bi_short_play_pop_rank_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_short_play_pop_rank_view`
(
  `dt`,
  `app_language`,
  `short_play_code`,
  `spend`,
  `watch_cnt`,
  `finish_reel_play_total_unt`,
  `reel_play_total_unt`,
  `finish_watch_rate`,
  `pay_unt`,
  `eff_watch_unt`,
  `pay_rate`,
  `all_income_fix_amt`,
  `avg_pay_amt`,
  `ad_amt_fix`,
  `impressions_cnt`,
  `ad_k_amt`,
  `cur_watch_cnt`,
  `pre_watch_cnt`,
  `watch_grow_rate`,
  `clicks`,
  `impressions`,
  `ctr`,
  `unlock_unt`,
  `acc_unlock_unt`,
  `lock_rate`,
  `like_click_unt`,
  `like_rate`,
  `search_score`,
  `watch_q1_cnt`,
  `watch_q2_cnt`,
  `watch_q3_cnt`,
  `watch_q4_cnt`,
  `finish_watch_q1_rate`,
  `finish_watch_q2_rate`,
  `finish_watch_q3_rate`,
  `finish_watch_q4_rate`,
  `pay_q1_rate`,
  `pay_q2_rate`,
  `pay_q3_rate`,
  `pay_q4_rate`,
  `avg_pay_q1_amt`,
  `avg_pay_q2_amt`,
  `avg_pay_q3_amt`,
  `avg_pay_q4_amt`,
  `ad_k_q1_amt`,
  `ad_k_q2_amt`,
  `ad_k_q3_amt`,
  `ad_k_q4_amt`,
  `watch_grow_q1_rate`,
  `watch_grow_q2_rate`,
  `watch_grow_q3_rate`,
  `watch_grow_q4_rate`,
  `ctr_q1_rate`,
  `ctr_q2_rate`,
  `ctr_q3_rate`,
  `ctr_q4_rate`,
  `lock_q1_rate`,
  `lock_q2_rate`,
  `lock_q3_rate`,
  `lock_q4_rate`,
  `like_q1_rate`,
  `like_q2_rate`,
  `like_q3_rate`,
  `like_q4_rate`,
  `watch_percent`,
  `finish_watch_percent`,
  `pay_percent`,
  `avg_pay_percent`,
  `ad_k_percent`,
  `watch_grow_percent`,
  `ctr_percent`,
  `lock_percent`,
  `like_percent`,
  `etl_time`,
  `origin_release_time`,
  `short_play_name`,
  `short_play_name_alias`,
  `language_name`,
  `short_play_type`,
  `short_play_business`,
  `short_play_screenwriter`,
  `short_play_chief_editor_of`,
  `short_play_chief_editor_of_z`,
  `short_play_content_team`,
  `total_episodes`
) AS
SELECT `ads`.`a`.`dt`, `ads`.`a`.`app_language`, `ads`.`a`.`short_play_code`, `ads`.`a`.`spend`, `ads`.`a`.`watch_cnt`, `ads`.`a`.`finish_reel_play_total_unt`, `ads`.`a`.`reel_play_total_unt`, `ads`.`a`.`finish_watch_rate`, `ads`.`a`.`pay_unt`, `ads`.`a`.`eff_watch_unt`, `ads`.`a`.`pay_rate`, `ads`.`a`.`all_income_fix_amt`, `ads`.`a`.`avg_pay_amt`, `ads`.`a`.`ad_amt_fix`, `ads`.`a`.`impressions_cnt`, `ads`.`a`.`ad_k_amt`, `ads`.`a`.`cur_watch_cnt`, `ads`.`a`.`pre_watch_cnt`, `ads`.`a`.`watch_grow_rate`, `ads`.`a`.`clicks`, `ads`.`a`.`impressions`, `ads`.`a`.`ctr`, `ads`.`a`.`unlock_unt`, `ads`.`a`.`acc_unlock_unt`, `ads`.`a`.`lock_rate`, `ads`.`a`.`like_click_unt`, `ads`.`a`.`like_rate`, `ads`.`a`.`search_score`, `ads`.`a`.`watch_q1_cnt`, `ads`.`a`.`watch_q2_cnt`, `ads`.`a`.`watch_q3_cnt`, `ads`.`a`.`watch_q4_cnt`, `ads`.`a`.`finish_watch_q1_rate`, `ads`.`a`.`finish_watch_q2_rate`, `ads`.`a`.`finish_watch_q3_rate`, `ads`.`a`.`finish_watch_q4_rate`, `ads`.`a`.`pay_q1_rate`, `ads`.`a`.`pay_q2_rate`, `ads`.`a`.`pay_q3_rate`, `ads`.`a`.`pay_q4_rate`, `ads`.`a`.`avg_pay_q1_amt`, `ads`.`a`.`avg_pay_q2_amt`, `ads`.`a`.`avg_pay_q3_amt`, `ads`.`a`.`avg_pay_q4_amt`, `ads`.`a`.`ad_k_q1_amt`, `ads`.`a`.`ad_k_q2_amt`, `ads`.`a`.`ad_k_q3_amt`, `ads`.`a`.`ad_k_q4_amt`, `ads`.`a`.`watch_grow_q1_rate`, `ads`.`a`.`watch_grow_q2_rate`, `ads`.`a`.`watch_grow_q3_rate`, `ads`.`a`.`watch_grow_q4_rate`, `ads`.`a`.`ctr_q1_rate`, `ads`.`a`.`ctr_q2_rate`, `ads`.`a`.`ctr_q3_rate`, `ads`.`a`.`ctr_q4_rate`, `ads`.`a`.`lock_q1_rate`, `ads`.`a`.`lock_q2_rate`, `ads`.`a`.`lock_q3_rate`, `ads`.`a`.`lock_q4_rate`, `ads`.`a`.`like_q1_rate`, `ads`.`a`.`like_q2_rate`, `ads`.`a`.`like_q3_rate`, `ads`.`a`.`like_q4_rate`, `ads`.`a`.`watch_percent`, `ads`.`a`.`finish_watch_percent`, `ads`.`a`.`pay_percent`, `ads`.`a`.`avg_pay_percent`, `ads`.`a`.`ad_k_percent`, `ads`.`a`.`watch_grow_percent`, `ads`.`a`.`ctr_percent`, `ads`.`a`.`lock_percent`, `ads`.`a`.`like_percent`, `ads`.`a`.`etl_time`, `dim`.`b`.`origin_release_time`, `dim`.`b`.`short_play_name`, `dim`.`b`.`short_play_name_alias`, `dim`.`b`.`language_name`, `dim`.`b`.`short_play_type`, `dim`.`b`.`short_play_business`, `dim`.`b`.`short_play_screenwriter`, `dim`.`b`.`short_play_chief_editor_of`, `dim`.`b`.`short_play_chief_editor_of_z`, `dim`.`b`.`short_play_content_team`, `dim`.`b`.`total_episodes`
FROM `ads`.`ads_bi_short_play_pop_rank_1d` AS `a` LEFT OUTER JOIN `dim`.`dim_short_play_info_view` AS `b` ON `ads`.`a`.`short_play_code` = `dim`.`b`.`short_play_code`;

-- ── ads.ads_bi_short_play_sub_renewal_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_short_play_sub_renewal_view`
(
  `dt` COMMENT "自然订阅日期",
  `channel` COMMENT "渠道,媒体",
  `short_play_code` COMMENT "短剧(归因剧code)",
  `app_language` COMMENT "app语言",
  `sub_unt` COMMENT "首订用户数",
  `renewal_1_unt` COMMENT "续订1次人数",
  `renewal_1_rate` COMMENT "续订1次率",
  `renewal_2_unt` COMMENT "续订2次人数",
  `renewal_2_rate` COMMENT "续订2次率",
  `renewal_3_unt` COMMENT "续订3次人数",
  `renewal_3_rate` COMMENT "续订3次率",
  `renewal_4_unt` COMMENT "续订4次人数",
  `renewal_4_rate` COMMENT "续订4次率",
  `renewal_5_unt` COMMENT "续订5次人数",
  `renewal_5_rate` COMMENT "续订5次率",
  `renewal_6_unt` COMMENT "续订6次人数",
  `renewal_6_rate` COMMENT "续订6次率",
  `renewal_7_unt` COMMENT "续订7次人数",
  `renewal_7_rate` COMMENT "续订7次率",
  `renewal_8_unt` COMMENT "续订8次人数",
  `renewal_8_rate` COMMENT "续订8次率",
  `renewal_9_unt` COMMENT "续订9次人数",
  `renewal_9_rate` COMMENT "续订9次率",
  `renewal_10_unt` COMMENT "续订10人数",
  `renewal_10_rate` COMMENT "续订10率",
  `renewal_over_10_unt` COMMENT "续订10次以人数",
  `renewal_over_10_rate` COMMENT "续订10次以率"
) AS
SELECT `t1`.`dt`, `t1`.`channel`, `t1`.`short_play_code`, `t1`.`app_language`, `t1`.`sub_unt`, `t1`.`renewal_1_unt`, round(`t1`.`renewal_1_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_2_unt`, round(`t1`.`renewal_2_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_3_unt`, round(`t1`.`renewal_3_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_4_unt`, round(`t1`.`renewal_4_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_5_unt`, round(`t1`.`renewal_5_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_6_unt`, round(`t1`.`renewal_6_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_7_unt`, round(`t1`.`renewal_7_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_8_unt`, round(`t1`.`renewal_8_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_9_unt`, round(`t1`.`renewal_9_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_10_unt`, round(`t1`.`renewal_10_unt` / `t1`.`sub_unt`, 4) AS `renewal_1_rate`, `t1`.`renewal_over_10_unt`, round(`t1`.`renewal_over_10_unt` / `t1`.`sub_unt`, 4) AS `renewal_over_10_untrate`
FROM (SELECT `dwd`.`a`.`dt`, ifnull(`adm`.`channel`, '自然用户') AS `channel`, coalesce(`adm`.`short_play_code`, `dim`.`sp`.`short_play_code`) AS `short_play_code`, `dwd`.`a`.`app_language`, count(DISTINCT `dwd`.`a`.`user_id`) AS `sub_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 1, `dwd`.`a`.`user_id`, NULL)) AS `renewal_1_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 2, `dwd`.`a`.`user_id`, NULL)) AS `renewal_2_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 3, `dwd`.`a`.`user_id`, NULL)) AS `renewal_3_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 4, `dwd`.`a`.`user_id`, NULL)) AS `renewal_4_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 5, `dwd`.`a`.`user_id`, NULL)) AS `renewal_5_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 6, `dwd`.`a`.`user_id`, NULL)) AS `renewal_6_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 7, `dwd`.`a`.`user_id`, NULL)) AS `renewal_7_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 8, `dwd`.`a`.`user_id`, NULL)) AS `renewal_8_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 9, `dwd`.`a`.`user_id`, NULL)) AS `renewal_9_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` >= 10, `dwd`.`a`.`user_id`, NULL)) AS `renewal_10_unt`, count(DISTINCT if(`dwd`.`a`.`renewal_count` > 10, `dwd`.`a`.`user_id`, NULL)) AS `renewal_over_10_unt`
FROM `dwd`.`dwd_trade_subscription_user_view` AS `a` LEFT OUTER JOIN (SELECT `dwd`.`dwd_ad_bs_ad_match_view`.`user_id`, `dwd`.`dwd_ad_bs_ad_match_view`.`cp_channel` AS `channel`, `dwd`.`dwd_ad_bs_ad_match_view`.`cp_short_play_code` AS `short_play_code`
FROM `dwd`.`dwd_ad_bs_ad_match_view`
WHERE `dwd`.`dwd_ad_bs_ad_match_view`.`is_stat_report` = 1) `adm` ON `dwd`.`a`.`user_id` = `adm`.`user_id` LEFT OUTER JOIN `dim`.`dim_user_account_view` AS `acc` ON `dwd`.`a`.`user_id` = `dim`.`acc`.`user_id` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `sp` ON `dim`.`acc`.`short_play_id` = `dim`.`sp`.`short_play_id`
WHERE (((`dwd`.`a`.`create_time` >= '2025-04-19') AND (`dwd`.`a`.`create_time` < (current_date()))) AND (`dwd`.`a`.`status` = 1)) AND (`dwd`.`a`.`first_subscription` = 1)
GROUP BY 1, 2, 3, 4) `t1`;

-- ── ads.ads_bi_sub_renewal_info_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_sub_renewal_info_view`
(
  `dt` COMMENT "自然订阅日期",
  `country_code` COMMENT "首次订阅对应的国家",
  `platform` COMMENT "首次订阅对应的平台",
  `app_language` COMMENT "界面语言",
  `channel` COMMENT "渠道",
  `short_play_code` COMMENT "剧code",
  `sub_type` COMMENT "订阅卡类型",
  `sku_id` COMMENT "订阅商品id",
  `sub_unt` COMMENT "首订用户数",
  `renewal_1` COMMENT "续订1次",
  `renewal_2` COMMENT "续订2 次",
  `renewal_3` COMMENT "续订3 次",
  `renewal_4` COMMENT "续订4 次",
  `renewal_5` COMMENT "续订5 次",
  `renewal_6` COMMENT "续订6 次",
  `renewal_7` COMMENT "续订7 次",
  `renewal_8` COMMENT "续订8 次",
  `renewal_9` COMMENT "续订9 次",
  `renewal_10` COMMENT "续订10次",
  `renewal_over_10` COMMENT "续订10次以上"
) AS
SELECT `y`.`dt`, `y`.`country_code`, `y`.`platform`, `y`.`app_language`, `y`.`channel`, `y`.`short_play_code`, `y`.`sub_type`, `y`.`sku_id`, count(1) AS `sub_unt`, count(if(`y`.`renewal_count` >= 1, 1, NULL)) AS `续订1次`, count(if(`y`.`renewal_count` >= 2, 1, NULL)) AS `续订2次`, count(if(`y`.`renewal_count` >= 3, 1, NULL)) AS `续订3次`, count(if(`y`.`renewal_count` >= 4, 1, NULL)) AS `续订4次`, count(if(`y`.`renewal_count` >= 5, 1, NULL)) AS `续订5次`, count(if(`y`.`renewal_count` >= 6, 1, NULL)) AS `续订6次`, count(if(`y`.`renewal_count` >= 7, 1, NULL)) AS `续订7次`, count(if(`y`.`renewal_count` >= 8, 1, NULL)) AS `续订8次`, count(if(`y`.`renewal_count` >= 9, 1, NULL)) AS `续订9次`, count(if(`y`.`renewal_count` >= 10, 1, NULL)) AS `续订10次`, count(if(`y`.`renewal_count` > 10, 1, NULL)) AS `续订10次以上`
FROM (SELECT `v`.`dt`, `v`.`country_code`, `v`.`platform`, `v`.`sub_type`, `v`.`sku_id`, `v`.`user_id`, `v`.`app_language`, ifnull(`adm`.`channel`, '自然用户') AS `channel`, coalesce(`adm`.`short_play_code`, `dim`.`sp`.`short_play_code`) AS `short_play_code`, `v`.`renewal_count`
FROM (SELECT date(`dwd`.`a`.`create_time`) AS `dt`, `dwd`.`a`.`user_id`, `dwd`.`a`.`sku_id`, `dwd`.`a`.`platform`, `dwd`.`a`.`country_code`, `dwd`.`a`.`app_language`, `dwd`.`a`.`first_subscription_order_no`, `dwd`.`a`.`create_time`, `dwd`.`a`.`renewal_count`, CASE WHEN (`dim`.`b`.`duration` = 7) THEN 'week_card' WHEN (`dim`.`b`.`duration` = 31) THEN 'month_card' WHEN (`dim`.`b`.`duration` = 365) THEN 'year_card' END AS `sub_type`, row_number() OVER (PARTITION BY `dwd`.`a`.`first_subscription_order_no` ORDER BY `dwd`.`a`.`create_time` ASC, `dwd`.`a`.`id` ASC ) AS `rk_asc`
FROM `dwd`.`dwd_trade_subscription_user_view` AS `a` LEFT OUTER JOIN `dim`.`dim_sub_product_info_view` AS `b` ON `dwd`.`a`.`product_id` = `dim`.`b`.`product_id`
WHERE (`dwd`.`a`.`create_time` >= '2025-04-19') AND (`dwd`.`a`.`status` = 1)) `v` LEFT OUTER JOIN (SELECT `dwd`.`dwd_ad_bs_ad_match_view`.`user_id`, `dwd`.`dwd_ad_bs_ad_match_view`.`cp_channel` AS `channel`, `dwd`.`dwd_ad_bs_ad_match_view`.`cp_short_play_code` AS `short_play_code`
FROM `dwd`.`dwd_ad_bs_ad_match_view`
WHERE `dwd`.`dwd_ad_bs_ad_match_view`.`is_stat_report` = 1) `adm` ON `v`.`user_id` = `adm`.`user_id` LEFT OUTER JOIN `dim`.`dim_user_account_view` AS `acc` ON `v`.`user_id` = `dim`.`acc`.`user_id` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `sp` ON `dim`.`acc`.`short_play_id` = `dim`.`sp`.`short_play_id`
WHERE `v`.`rk_asc` = 1) `y`
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8;

-- ── ads.ads_bi_user_group_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bi_user_group_view`
(
  `dt` COMMENT "日期",
  `country_code` COMMENT "国家",
  `reg_country_code` COMMENT "注册国家",
  `platform` COMMENT "设备",
  `monetization_id` COMMENT "策略id",
  `audience_id` COMMENT "受众群id",
  `reg_dt` COMMENT "用户注册日期",
  `is_new` COMMENT "是否新用户",
  `is_sub` COMMENT "是否在订阅期",
  `inapp_template_id` COMMENT "内购模板id",
  `sub_template_id` COMMENT "订阅模板id",
  `sku_id` COMMENT "sku_id",
  `product_id` COMMENT "product_id",
  `product_name` COMMENT "product_name",
  `renewal_count` COMMENT "续订次数",
  `unt` COMMENT "用户数",
  `pay_unt` COMMENT "付费用户数",
  `pay_amt` COMMENT "充值金额",
  `pay_cnt` COMMENT "订单数量",
  `subscribe_unt` COMMENT "订阅用户数",
  `renewal_pay_amt` COMMENT "续订金额"
) AS
SELECT `t1`.`dt`, `t1`.`country_code`, `t1`.`reg_country_code`, `t1`.`platform`, `t1`.`monetization_id`, `t1`.`audience_id`, `t1`.`reg_dt`, `t1`.`is_new`, `t1`.`is_sub`, `t1`.`inapp_template_id`, `t1`.`sub_template_id`, `t1`.`sku_id`, `t1`.`product_id`, `t1`.`product_name`, `t1`.`renewal_count`, bitmap_union(`t1`.`unt`) AS `unt`, bitmap_union(`t1`.`pay_unt`) AS `pay_unt`, sum(`t1`.`pay_amt`) AS `pay_amt`, sum(`t1`.`pay_cnt`) AS `pay_cnt`, bitmap_union(`t1`.`subscribe_unt`) AS `subscribe_unt`, sum(`t1`.`renewal_pay_amt`) AS `renewal_pay_amt`
FROM (SELECT `ads`.`ads_bi_audiences_event_user_group_mid0`.`dt`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`country_code`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`reg_country_code`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`platform`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`monetization_id`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`audience_id`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`reg_dt`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`is_new`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`is_sub`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`inapp_template_id`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`sub_template_id`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`sku_id`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`product_id`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`product_name`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`renewal_count`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`unt`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`pay_unt`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`pay_amt`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`pay_cnt`, `ads`.`ads_bi_audiences_event_user_group_mid0`.`subscribe_unt`, 0 AS `renewal_pay_amt`
FROM `ads`.`ads_bi_audiences_event_user_group_mid0` UNION ALL SELECT `ads`.`ads_bi_audiences_event_user_group_mid2`.`dt`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`country_code`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`reg_country_code`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`platform`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`monetization_id`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`audience_id`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`reg_dt`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`is_new`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`is_sub`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`inapp_template_id`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`sub_template_id`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`sku_id`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`product_id`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`product_name`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`renewal_count`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`unt`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`unt` AS `pay_unt`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`pay_amt`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`pay_cnt`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`unt` AS `subscribe_unt`, `ads`.`ads_bi_audiences_event_user_group_mid2`.`renewal_pay_amt`
FROM `ads`.`ads_bi_audiences_event_user_group_mid2`) `t1`
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15;

-- ── ads.ads_bs_day_report_research_v3_view1 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_report_research_v3_view1`
(
  `dt`,
  `country_code`,
  `campaign_id`,
  `platform`,
  `campaign_name`,
  `spend`,
  `clicks`,
  `impressions`,
  `gross_impressions`,
  `pv`,
  `button_clicks`,
  `all_income`,
  `all_pay`,
  `all_ad_income`,
  `new_user_income`,
  `new_user_pay`,
  `new_ad_income`,
  `new_user_count`,
  `new_user_pay_count`,
  `pay_user_count`,
  `active_user_count`,
  `create_time`,
  `update_time`,
  `cost_update_time`,
  `new_user_ad_count`,
  `user_ad_count`,
  `all_order`,
  `all_subscription`,
  `all_subscription_net`,
  `new_user_order`,
  `new_user_subscription`,
  `new_user_subscription_net`,
  `order_user_count`,
  `subscription_user_count`,
  `new_user_order_count`,
  `new_user_subscription_count`,
  `all_income_fix`,
  `all_ad_income_fix`,
  `new_user_income_fix`,
  `new_ad_income_fix`,
  `subscription_refund_count`,
  `new_user_subscription_refund_count`,
  `spend_net`,
  `dau`,
  `pay_net_amt`,
  `new_user_pay_net_amt`,
  `pay_unt`,
  `order_unt`,
  `sub_unt`,
  `new_unt`,
  `new_pay_unt`,
  `new_order_unt`,
  `new_sub_unt`,
  `ad_unt`,
  `new_ad_unt`,
  `refund_unt`,
  `new_refund_unt`,
  `language_code`,
  `language_name`
) AS
SELECT `ads`.`a`.`dt`, `ads`.`a`.`country_code`, `ads`.`a`.`campaign_id`, `ads`.`a`.`platform`, `ads`.`a`.`campaign_name`, `ads`.`a`.`spend`, `ads`.`a`.`clicks`, `ads`.`a`.`impressions`, `ads`.`a`.`gross_impressions`, `ads`.`a`.`pv`, `ads`.`a`.`button_clicks`, `ads`.`a`.`all_income`, `ads`.`a`.`all_pay`, `ads`.`a`.`all_ad_income`, `ads`.`a`.`new_user_income`, `ads`.`a`.`new_user_pay`, `ads`.`a`.`new_ad_income`, `ads`.`a`.`new_user_count`, `ads`.`a`.`new_user_pay_count`, `ads`.`a`.`pay_user_count`, `ads`.`a`.`active_user_count`, `ads`.`a`.`create_time`, `ads`.`a`.`update_time`, `ads`.`a`.`cost_update_time`, `ads`.`a`.`new_user_ad_count`, `ads`.`a`.`user_ad_count`, `ads`.`a`.`all_order`, `ads`.`a`.`all_subscription`, `ads`.`a`.`all_subscription_net`, `ads`.`a`.`new_user_order`, `ads`.`a`.`new_user_subscription`, `ads`.`a`.`new_user_subscription_net`, `ads`.`a`.`order_user_count`, `ads`.`a`.`subscription_user_count`, `ads`.`a`.`new_user_order_count`, `ads`.`a`.`new_user_subscription_count`, `ads`.`a`.`all_income_fix`, `ads`.`a`.`all_ad_income_fix`, `ads`.`a`.`new_user_income_fix`, `ads`.`a`.`new_ad_income_fix`, `ads`.`a`.`subscription_refund_count`, `ads`.`a`.`new_user_subscription_refund_count`, `ads`.`a`.`spend_net`, `ads`.`a`.`dau`, `ads`.`a`.`pay_net_amt`, `ads`.`a`.`new_user_pay_net_amt`, `ads`.`a`.`pay_unt`, `ads`.`a`.`order_unt`, `ads`.`a`.`sub_unt`, `ads`.`a`.`new_unt`, `ads`.`a`.`new_pay_unt`, `ads`.`a`.`new_order_unt`, `ads`.`a`.`new_sub_unt`, `ads`.`a`.`ad_unt`, `ads`.`a`.`new_ad_unt`, `ads`.`a`.`refund_unt`, `ads`.`a`.`new_refund_unt`, `dim`.`c`.`language_code`, `dim`.`c`.`language_name`
FROM `ads`.`ads_bs_day_report_research_v3` AS `a` LEFT OUTER JOIN `dim`.`dim_mg_campaign_info_view` AS `b` ON `ads`.`a`.`campaign_id` = `dim`.`b`.`campaign_id` LEFT OUTER JOIN `dim`.`dim_short_play_info_view` AS `c` ON `dim`.`b`.`short_play_code` = `dim`.`c`.`short_play_code`;

-- ── ads.ads_bs_day_report_research_v3_view3 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_report_research_v3_view3`
(
  `dt`,
  `country_code`,
  `campaign_id`,
  `platform`,
  `campaign_name`,
  `spend`,
  `clicks`,
  `impressions`,
  `gross_impressions`,
  `pv`,
  `button_clicks`,
  `all_income`,
  `all_pay`,
  `all_ad_income`,
  `new_user_income`,
  `new_user_pay`,
  `new_ad_income`,
  `new_user_count`,
  `new_user_pay_count`,
  `pay_user_count`,
  `active_user_count`,
  `create_time`,
  `update_time`,
  `cost_update_time`,
  `new_user_ad_count`,
  `user_ad_count`,
  `all_order`,
  `all_subscription`,
  `all_subscription_net`,
  `new_user_order`,
  `new_user_subscription`,
  `new_user_subscription_net`,
  `order_user_count`,
  `subscription_user_count`,
  `new_user_order_count`,
  `new_user_subscription_count`,
  `all_income_fix`,
  `all_ad_income_fix`,
  `new_user_income_fix`,
  `new_ad_income_fix`,
  `subscription_refund_count`,
  `new_user_subscription_refund_count`,
  `spend_net`,
  `dau`,
  `pay_net_amt`,
  `new_user_pay_net_amt`,
  `pay_unt`,
  `order_unt`,
  `sub_unt`,
  `new_unt`,
  `new_pay_unt`,
  `new_order_unt`,
  `new_sub_unt`,
  `ad_unt`,
  `new_ad_unt`,
  `refund_unt`,
  `new_refund_unt`,
  `channel`
) AS
SELECT `ads`.`a`.`dt`, `ads`.`a`.`country_code`, `ads`.`a`.`campaign_id`, `ads`.`a`.`platform`, `ads`.`a`.`campaign_name`, `ads`.`a`.`spend`, `ads`.`a`.`clicks`, `ads`.`a`.`impressions`, `ads`.`a`.`gross_impressions`, `ads`.`a`.`pv`, `ads`.`a`.`button_clicks`, `ads`.`a`.`all_income`, `ads`.`a`.`all_pay`, `ads`.`a`.`all_ad_income`, `ads`.`a`.`new_user_income`, `ads`.`a`.`new_user_pay`, `ads`.`a`.`new_ad_income`, `ads`.`a`.`new_user_count`, `ads`.`a`.`new_user_pay_count`, `ads`.`a`.`pay_user_count`, `ads`.`a`.`active_user_count`, `ads`.`a`.`create_time`, `ads`.`a`.`update_time`, `ads`.`a`.`cost_update_time`, `ads`.`a`.`new_user_ad_count`, `ads`.`a`.`user_ad_count`, `ads`.`a`.`all_order`, `ads`.`a`.`all_subscription`, `ads`.`a`.`all_subscription_net`, `ads`.`a`.`new_user_order`, `ads`.`a`.`new_user_subscription`, `ads`.`a`.`new_user_subscription_net`, `ads`.`a`.`order_user_count`, `ads`.`a`.`subscription_user_count`, `ads`.`a`.`new_user_order_count`, `ads`.`a`.`new_user_subscription_count`, `ads`.`a`.`all_income_fix`, `ads`.`a`.`all_ad_income_fix`, `ads`.`a`.`new_user_income_fix`, `ads`.`a`.`new_ad_income_fix`, `ads`.`a`.`subscription_refund_count`, `ads`.`a`.`new_user_subscription_refund_count`, `ads`.`a`.`spend_net`, `ads`.`a`.`dau`, `ads`.`a`.`pay_net_amt`, `ads`.`a`.`new_user_pay_net_amt`, `ads`.`a`.`pay_unt`, `ads`.`a`.`order_unt`, `ads`.`a`.`sub_unt`, `ads`.`a`.`new_unt`, `ads`.`a`.`new_pay_unt`, `ads`.`a`.`new_order_unt`, `ads`.`a`.`new_sub_unt`, `ads`.`a`.`ad_unt`, `ads`.`a`.`new_ad_unt`, `ads`.`a`.`refund_unt`, `ads`.`a`.`new_refund_unt`, `dim`.`b`.`channel`
FROM `ads`.`ads_bs_day_report_research_v3` AS `a` LEFT OUTER JOIN `dim`.`dim_mg_campaign_info_view` AS `b` ON `ads`.`a`.`campaign_id` = `dim`.`b`.`campaign_id`;

-- ── ads.ads_bs_day_report_v3_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_report_v3_view`
(
  `dt`,
  `country_code`,
  `campaign_id`,
  `platform`,
  `campaign_name`,
  `spend`,
  `clicks`,
  `impressions`,
  `gross_impressions`,
  `pv`,
  `button_clicks`,
  `all_income`,
  `all_pay`,
  `all_ad_income`,
  `new_user_income`,
  `new_user_pay`,
  `new_ad_income`,
  `new_user_count`,
  `new_user_pay_count`,
  `pay_user_count`,
  `active_user_count`,
  `create_time`,
  `update_time`,
  `cost_update_time`,
  `new_user_ad_count`,
  `user_ad_count`,
  `all_order`,
  `all_subscription`,
  `all_subscription_net`,
  `new_user_order`,
  `new_user_subscription`,
  `new_user_subscription_net`,
  `order_user_count`,
  `subscription_user_count`,
  `new_user_order_count`,
  `new_user_subscription_count`,
  `all_income_fix`,
  `all_ad_income_fix`,
  `new_user_income_fix`,
  `new_ad_income_fix`,
  `subscription_refund_count`,
  `new_user_subscription_refund_count`,
  `spend_net`,
  `dau`,
  `pay_net_amt`,
  `new_user_pay_net_amt`,
  `pay_unt`,
  `order_unt`,
  `sub_unt`,
  `new_unt`,
  `new_pay_unt`,
  `new_order_unt`,
  `new_sub_unt`,
  `ad_unt`,
  `new_ad_unt`,
  `refund_unt`,
  `new_refund_unt`,
  `short_play_code`,
  `total_episodes`,
  `origin_release_time`,
  `short_play_name`,
  `short_play_name_alias`,
  `short_play_type`,
  `short_play_business`,
  `short_play_screenwriter`,
  `short_play_chief_editor_of`,
  `short_play_chief_editor_of_z`,
  `short_play_content_team`,
  `language_code`,
  `language_name`
) AS
SELECT `ads`.`a`.`dt`, `ads`.`a`.`country_code`, `ads`.`a`.`campaign_id`, `ads`.`a`.`platform`, `ads`.`a`.`campaign_name`, `ads`.`a`.`spend`, `ads`.`a`.`clicks`, `ads`.`a`.`impressions`, `ads`.`a`.`gross_impressions`, `ads`.`a`.`pv`, `ads`.`a`.`button_clicks`, `ads`.`a`.`all_income`, `ads`.`a`.`all_pay`, `ads`.`a`.`all_ad_income`, `ads`.`a`.`new_user_income`, `ads`.`a`.`new_user_pay`, `ads`.`a`.`new_ad_income`, `ads`.`a`.`new_user_count`, `ads`.`a`.`new_user_pay_count`, `ads`.`a`.`pay_user_count`, `ads`.`a`.`active_user_count`, `ads`.`a`.`create_time`, `ads`.`a`.`update_time`, `ads`.`a`.`cost_update_time`, `ads`.`a`.`new_user_ad_count`, `ads`.`a`.`user_ad_count`, `ads`.`a`.`all_order`, `ads`.`a`.`all_subscription`, `ads`.`a`.`all_subscription_net`, `ads`.`a`.`new_user_order`, `ads`.`a`.`new_user_subscription`, `ads`.`a`.`new_user_subscription_net`, `ads`.`a`.`order_user_count`, `ads`.`a`.`subscription_user_count`, `ads`.`a`.`new_user_order_count`, `ads`.`a`.`new_user_subscription_count`, `ads`.`a`.`all_income_fix`, `ads`.`a`.`all_ad_income_fix`, `ads`.`a`.`new_user_income_fix`, `ads`.`a`.`new_ad_income_fix`, `ads`.`a`.`subscription_refund_count`, `ads`.`a`.`new_user_subscription_refund_count`, `ads`.`a`.`spend_net`, `ads`.`a`.`dau`, `ads`.`a`.`pay_net_amt`, `ads`.`a`.`new_user_pay_net_amt`, `ads`.`a`.`pay_unt`, `ads`.`a`.`order_unt`, `ads`.`a`.`sub_unt`, `ads`.`a`.`new_unt`, `ads`.`a`.`new_pay_unt`, `ads`.`a`.`new_order_unt`, `ads`.`a`.`new_sub_unt`, `ads`.`a`.`ad_unt`, `ads`.`a`.`new_ad_unt`, `ads`.`a`.`refund_unt`, `ads`.`a`.`new_refund_unt`, `dim`.`b`.`short_play_code`, `dim`.`c`.`total_episodes`, `dim`.`c`.`origin_release_time`, `dim`.`c`.`short_play_name`, `dim`.`c`.`short_play_name_alias`, `dim`.`c`.`short_play_type`, `dim`.`c`.`short_play_business`, `dim`.`c`.`short_play_screenwriter`, `dim`.`c`.`short_play_chief_editor_of`, `dim`.`c`.`short_play_chief_editor_of_z`, `dim`.`c`.`short_play_content_team`, `dim`.`c`.`language_code`, `dim`.`c`.`language_name`
FROM `ads`.`ads_bs_day_report_v3` AS `a` LEFT OUTER JOIN `dim`.`dim_mg_campaign_info_view` AS `b` ON `ads`.`a`.`campaign_id` = `dim`.`b`.`campaign_id` LEFT OUTER JOIN `dim`.`dim_short_play_info_view` AS `c` ON `dim`.`b`.`short_play_code` = `dim`.`c`.`short_play_code`;

-- ── ads.ads_bs_day_report_v3_view2 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_report_v3_view2`
(
  `dt`,
  `short_play_code`,
  `total_episodes`,
  `origin_release_time`,
  `short_play_name`,
  `short_play_name_alias`,
  `short_play_type`,
  `short_play_business`,
  `short_play_screenwriter`,
  `short_play_chief_editor_of`,
  `short_play_chief_editor_of_z`,
  `short_play_content_team`,
  `language_code`,
  `language_name`,
  `spend`,
  `impressions`,
  `clicks`,
  `new_user_count`,
  `pay_user_count`,
  `new_user_income_fix`,
  `all_pay`,
  `all_ad_income`,
  `new_user_pay_count`,
  `new_user_order_count`,
  `new_user_pay`,
  `new_ad_income_fix`,
  `pv`,
  `button_clicks`,
  `all_income`,
  `all_subscription`,
  `new_user_subscription`,
  `subscription_user_count`,
  `new_user_subscription_count`,
  `subscription_refund_count`,
  `new_user_subscription_refund_count`
) AS
SELECT `ads`.`a`.`dt`, `dim`.`c`.`short_play_code`, `dim`.`c`.`total_episodes`, `dim`.`c`.`origin_release_time`, `dim`.`c`.`short_play_name`, `dim`.`c`.`short_play_name_alias`, `dim`.`c`.`short_play_type`, `dim`.`c`.`short_play_business`, `dim`.`c`.`short_play_screenwriter`, `dim`.`c`.`short_play_chief_editor_of`, `dim`.`c`.`short_play_chief_editor_of_z`, `dim`.`c`.`short_play_content_team`, `dim`.`c`.`language_code`, `dim`.`c`.`language_name`, sum(`ads`.`a`.`spend`) AS `spend`, sum(`ads`.`a`.`impressions`) AS `impressions`, sum(`ads`.`a`.`clicks`) AS `clicks`, sum(`ads`.`a`.`new_user_count`) AS `new_user_count`, sum(`ads`.`a`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`a`.`new_user_income_fix`) AS `new_user_income_fix`, sum(`ads`.`a`.`all_pay`) AS `all_pay`, sum(`ads`.`a`.`all_ad_income_fix`) AS `all_ad_income`, sum(`ads`.`a`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`a`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`a`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`a`.`new_ad_income_fix`) AS `new_ad_income_fix`, sum(`ads`.`a`.`pv`) AS `pv`, sum(`ads`.`a`.`button_clicks`) AS `button_clicks`, sum(`ads`.`a`.`all_income_fix`) AS `all_income`, sum(`ads`.`a`.`all_subscription`) AS `all_subscription`, sum(`ads`.`a`.`new_user_subscription`) AS `new_user_subscription`, sum(`ads`.`a`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`a`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`a`.`subscription_refund_count`) AS `subscription_refund_count`, sum(`ads`.`a`.`new_user_subscription_refund_count`) AS `new_user_subscription_refund_count`
FROM `ads`.`ads_bs_day_report_v3` AS `a` LEFT OUTER JOIN `dim`.`dim_mg_campaign_info_view` AS `b` ON `ads`.`a`.`campaign_id` = `dim`.`b`.`campaign_id` LEFT OUTER JOIN `dim`.`dim_short_play_info_view` AS `c` ON `dim`.`b`.`short_play_code` = `dim`.`c`.`short_play_code`
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 UNION ALL SELECT `ads`.`a`.`dt`, `dim`.`b`.`short_play_code`, `dim`.`b`.`total_episodes`, `dim`.`b`.`origin_release_time`, `dim`.`b`.`short_play_name`, `dim`.`b`.`short_play_name_alias`, `dim`.`b`.`short_play_type`, `dim`.`b`.`short_play_business`, `dim`.`b`.`short_play_screenwriter`, `dim`.`b`.`short_play_chief_editor_of`, `dim`.`b`.`short_play_chief_editor_of_z`, `dim`.`b`.`short_play_content_team`, `dim`.`b`.`language_code`, `dim`.`b`.`language_name`, 0 AS `spend`, 0 AS `impressions`, 0 AS `clicks`, sum(`ads`.`a`.`new_user_count`) AS `new_user_count`, sum(`ads`.`a`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`a`.`new_user_income_fix`) AS `new_user_income_fix`, sum(`ads`.`a`.`all_pay`) AS `all_pay`, sum(`ads`.`a`.`all_ad_income_fix`) AS `all_ad_income`, sum(`ads`.`a`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`a`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`a`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`a`.`new_ad_income_fix`) AS `new_ad_income_fix`, 0 AS `pv`, 0 AS `button_clicks`, sum(`ads`.`a`.`all_pay` + `ads`.`a`.`all_ad_income_fix`) AS `all_income`, sum(`ads`.`a`.`all_subscription`) AS `all_subscription`, sum(`ads`.`a`.`new_user_subscription`) AS `new_user_subscription`, sum(`ads`.`a`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`a`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`a`.`subscription_refund_count`) AS `subscription_refund_count`, sum(`ads`.`a`.`new_user_subscription_refund_count`) AS `new_user_subscription_refund_count`
FROM `ads`.`ads_bs_natural_user_short_play_stats_v3` AS `a` LEFT OUTER JOIN `dim`.`dim_short_play_info_view` AS `b` ON `ads`.`a`.`short_play_id` = `dim`.`b`.`short_play_id`
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14;

-- ── ads.ads_bs_day_report_v3_view3 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_report_v3_view3`
(
  `dt`,
  `country_code`,
  `campaign_id`,
  `platform`,
  `campaign_name`,
  `spend`,
  `clicks`,
  `impressions`,
  `gross_impressions`,
  `pv`,
  `button_clicks`,
  `all_income`,
  `all_pay`,
  `all_ad_income`,
  `new_user_income`,
  `new_user_pay`,
  `new_ad_income`,
  `new_user_count`,
  `new_user_pay_count`,
  `pay_user_count`,
  `active_user_count`,
  `create_time`,
  `update_time`,
  `cost_update_time`,
  `new_user_ad_count`,
  `user_ad_count`,
  `all_order`,
  `all_subscription`,
  `all_subscription_net`,
  `new_user_order`,
  `new_user_subscription`,
  `new_user_subscription_net`,
  `order_user_count`,
  `subscription_user_count`,
  `new_user_order_count`,
  `new_user_subscription_count`,
  `all_income_fix`,
  `all_ad_income_fix`,
  `new_user_income_fix`,
  `new_ad_income_fix`,
  `subscription_refund_count`,
  `new_user_subscription_refund_count`,
  `spend_net`,
  `dau`,
  `pay_net_amt`,
  `new_user_pay_net_amt`,
  `pay_unt`,
  `order_unt`,
  `sub_unt`,
  `new_unt`,
  `new_pay_unt`,
  `new_order_unt`,
  `new_sub_unt`,
  `ad_unt`,
  `new_ad_unt`,
  `refund_unt`,
  `new_refund_unt`,
  `channel`
) AS
SELECT `ads`.`a`.`dt`, `ads`.`a`.`country_code`, `ads`.`a`.`campaign_id`, `ads`.`a`.`platform`, `ads`.`a`.`campaign_name`, `ads`.`a`.`spend`, `ads`.`a`.`clicks`, `ads`.`a`.`impressions`, `ads`.`a`.`gross_impressions`, `ads`.`a`.`pv`, `ads`.`a`.`button_clicks`, `ads`.`a`.`all_income`, `ads`.`a`.`all_pay`, `ads`.`a`.`all_ad_income`, `ads`.`a`.`new_user_income`, `ads`.`a`.`new_user_pay`, `ads`.`a`.`new_ad_income`, `ads`.`a`.`new_user_count`, `ads`.`a`.`new_user_pay_count`, `ads`.`a`.`pay_user_count`, `ads`.`a`.`active_user_count`, `ads`.`a`.`create_time`, `ads`.`a`.`update_time`, `ads`.`a`.`cost_update_time`, `ads`.`a`.`new_user_ad_count`, `ads`.`a`.`user_ad_count`, `ads`.`a`.`all_order`, `ads`.`a`.`all_subscription`, `ads`.`a`.`all_subscription_net`, `ads`.`a`.`new_user_order`, `ads`.`a`.`new_user_subscription`, `ads`.`a`.`new_user_subscription_net`, `ads`.`a`.`order_user_count`, `ads`.`a`.`subscription_user_count`, `ads`.`a`.`new_user_order_count`, `ads`.`a`.`new_user_subscription_count`, `ads`.`a`.`all_income_fix`, `ads`.`a`.`all_ad_income_fix`, `ads`.`a`.`new_user_income_fix`, `ads`.`a`.`new_ad_income_fix`, `ads`.`a`.`subscription_refund_count`, `ads`.`a`.`new_user_subscription_refund_count`, `ads`.`a`.`spend_net`, `ads`.`a`.`dau`, `ads`.`a`.`pay_net_amt`, `ads`.`a`.`new_user_pay_net_amt`, `ads`.`a`.`pay_unt`, `ads`.`a`.`order_unt`, `ads`.`a`.`sub_unt`, `ads`.`a`.`new_unt`, `ads`.`a`.`new_pay_unt`, `ads`.`a`.`new_order_unt`, `ads`.`a`.`new_sub_unt`, `ads`.`a`.`ad_unt`, `ads`.`a`.`new_ad_unt`, `ads`.`a`.`refund_unt`, `ads`.`a`.`new_refund_unt`, `dim`.`b`.`channel`
FROM `ads`.`ads_bs_day_report_v3` AS `a` LEFT OUTER JOIN `dim`.`dim_mg_campaign_info_view` AS `b` ON `ads`.`a`.`campaign_id` = `dim`.`b`.`campaign_id`;

-- ── ads.ads_bs_day_stats_research_v3 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_stats_research_v3`
(
  `dt` COMMENT "统计日期",
  `all_income` COMMENT "总收入",
  `all_pay` COMMENT "内购+订阅总收入",
  `all_ad_income` COMMENT "广告总收入",
  `all_cost` COMMENT "总消耗",
  `all_order` COMMENT "内购收入",
  `all_subscription` COMMENT "订阅收入",
  `all_income_fix` COMMENT "总收入（修正后）",
  `all_ad_income_fix` COMMENT "广告总收入（修正后）",
  `all_income_net` COMMENT "净总收入",
  `all_cost_net` COMMENT "净总消耗",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间"
) AS
SELECT CAST(`ads`.`t1`.`dt` AS DATE) AS `dt`, sum(`ads`.`t1`.`all_income`) AS `all_income`, sum(`ads`.`t1`.`all_pay`) AS `all_pay`, sum(`ads`.`t1`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`t1`.`spend`) AS `all_cost`, sum(`ads`.`t1`.`all_order`) AS `all_order`, sum(`ads`.`t1`.`all_subscription`) AS `all_subscription`, sum(`ads`.`t1`.`all_income_fix`) AS `all_income_fix`, sum(`ads`.`t1`.`all_ad_income_fix`) AS `all_ad_income_fix`, ((sum(`ads`.`t1`.`all_subscription_net`)) + (sum(`ads`.`t1`.`all_ad_income_fix`))) + (sum(`ads`.`t1`.`pay_net_amt`)) AS `all_income_net`, sum(`ads`.`t1`.`spend_net`) AS `all_cost_net`, now() AS `create_time`, now() AS `update_time`
FROM `ads`.`ads_bs_day_report_research_v3` AS `t1`
GROUP BY `ads`.`t1`.`dt`;

-- ── ads.ads_bs_day_stats_v2 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_stats_v2`
(
  `dt` COMMENT "统计日期",
  `all_income` COMMENT "总收入",
  `all_pay` COMMENT "内购+订阅总收入",
  `all_ad_income` COMMENT "广告总收入",
  `all_cost` COMMENT "总消耗",
  `all_order` COMMENT "内购收入",
  `all_subscription` COMMENT "订阅收入",
  `all_income_fix` COMMENT "总收入（修正后）",
  `all_ad_income_fix` COMMENT "广告总收入（修正后）",
  `all_income_net` COMMENT "净总收入",
  `all_cost_net` COMMENT "净总消耗",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间"
) AS
SELECT `ads`.`t1`.`dt`, sum(`ads`.`t1`.`all_income`) AS `all_income`, sum(`ads`.`t1`.`all_pay`) AS `all_pay`, sum(`ads`.`t1`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`t1`.`spend`) AS `all_cost`, sum(`ads`.`t1`.`all_order`) AS `all_order`, sum(`ads`.`t1`.`all_subscription`) AS `all_subscription`, sum(`ads`.`t1`.`all_income_fix`) AS `all_income_fix`, sum(`ads`.`t1`.`all_ad_income_fix`) AS `all_ad_income_fix`, ((ifnull(sum(`ads`.`t1`.`all_subscription_net`), 0)) + (ifnull(sum(`ads`.`t1`.`all_ad_income_fix`), 0))) + (ifnull(sum(`ads`.`t1`.`pay_net_amt`), 0)) AS `all_income_net`, sum(`ads`.`t1`.`spend_net`) AS `all_cost_net`, now() AS `create_time`, now() AS `update_time`
FROM `ads`.`ads_bs_day_report_v2` AS `t1`
GROUP BY 1;

-- ── ads.ads_bs_day_stats_v3 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_stats_v3`
(
  `dt`,
  `all_income`,
  `all_pay`,
  `all_ad_income`,
  `all_cost`,
  `all_order`,
  `all_subscription`,
  `all_income_fix`,
  `all_ad_income_fix`,
  `all_income_net`,
  `all_cost_net`,
  `create_time`,
  `update_time`
) AS
SELECT `ads`.`t1`.`dt`, sum(`ads`.`t1`.`all_income`) AS `all_income`, sum(`ads`.`t1`.`all_pay`) AS `all_pay`, sum(`ads`.`t1`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`t1`.`spend`) AS `all_cost`, sum(`ads`.`t1`.`all_order`) AS `all_order`, sum(`ads`.`t1`.`all_subscription`) AS `all_subscription`, sum(`ads`.`t1`.`all_income_fix`) AS `all_income_fix`, sum(`ads`.`t1`.`all_ad_income_fix`) AS `all_ad_income_fix`, sum(`ads`.`t1`.`all_income_net`) AS `all_income_net`, sum(`ads`.`t1`.`spend_net`) AS `all_cost_net`, max(`ads`.`t1`.`create_time`) AS `create_time`, max(`ads`.`t1`.`update_time`) AS `update_time`
FROM `ads`.`ads_bs_day_report_v3` AS `t1`
GROUP BY `ads`.`t1`.`dt`;

-- ── ads.ads_bs_day_stats_v3_new ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_stats_v3_new`
(
  `dt` COMMENT "统计日期",
  `all_income` COMMENT "总收入",
  `all_pay` COMMENT "内购+订阅总收入",
  `all_ad_income` COMMENT "广告总收入",
  `all_cost` COMMENT "总消耗",
  `all_order` COMMENT "内购收入",
  `all_subscription` COMMENT "订阅收入",
  `all_income_fix` COMMENT "总收入（修正后）",
  `all_ad_income_fix` COMMENT "广告总收入（修正后）",
  `all_income_net` COMMENT "净总收入",
  `all_cost_net` COMMENT "净总消耗",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间"
) AS
SELECT CAST(`ads`.`t1`.`dt` AS DATE) AS `dt`, sum(`ads`.`t1`.`all_income`) AS `all_income`, sum(`ads`.`t1`.`all_pay`) AS `all_pay`, sum(`ads`.`t1`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`t1`.`spend`) AS `all_cost`, sum(`ads`.`t1`.`all_order`) AS `all_order`, sum(`ads`.`t1`.`all_subscription`) AS `all_subscription`, sum(`ads`.`t1`.`all_income_fix`) AS `all_income_fix`, sum(`ads`.`t1`.`all_ad_income_fix`) AS `all_ad_income_fix`, sum(`ads`.`t1`.`all_income_net`) AS `all_income_net`, sum(`ads`.`t1`.`spend_net`) AS `all_cost_net`, now() AS `create_time`, now() AS `update_time`
FROM `ads`.`ads_bs_day_report_v3` AS `t1`
GROUP BY `ads`.`t1`.`dt`;

-- ── ads.ads_bs_day_stats_v5 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_day_stats_v5`
(
  `dt` COMMENT "统计日期",
  `all_income` COMMENT "总收入",
  `all_pay` COMMENT "内购+订阅总收入",
  `all_ad_income` COMMENT "广告总收入",
  `all_cost` COMMENT "总消耗",
  `all_order` COMMENT "内购收入",
  `all_subscription` COMMENT "订阅收入",
  `all_income_fix` COMMENT "总收入（修正后）",
  `all_ad_income_fix` COMMENT "广告总收入（修正后）",
  `all_income_net` COMMENT "净总收入",
  `all_cost_net` COMMENT "净总消耗",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间"
) AS
SELECT CAST(`ads`.`t1`.`dt` AS DATE) AS `dt`, sum(`ads`.`t1`.`all_income`) AS `all_income`, sum(`ads`.`t1`.`all_pay`) AS `all_pay`, sum(`ads`.`t1`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`t1`.`spend`) AS `all_cost`, sum(`ads`.`t1`.`all_order`) AS `all_order`, sum(`ads`.`t1`.`all_subscription`) AS `all_subscription`, sum(`ads`.`t1`.`all_income_fix`) AS `all_income_fix`, sum(`ads`.`t1`.`all_ad_income_fix`) AS `all_ad_income_fix`, ((sum(`ads`.`t1`.`all_subscription_net`)) + (sum(`ads`.`t1`.`all_ad_income_fix`))) + (sum(`ads`.`t1`.`pay_net_amt`)) AS `all_income_net`, sum(`ads`.`t1`.`spend_net`) AS `all_cost_net`, max(`ads`.`t1`.`create_time`) AS `create_time`, max(`ads`.`t1`.`update_time`) AS `update_time`
FROM `ads`.`ads_bs_day_report_v5` AS `t1`
GROUP BY `ads`.`t1`.`dt`;

-- ── ads.ads_bs_platform_day_report_v3 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_platform_day_report_v3`
(
  `dt` COMMENT "日期",
  `country_code` COMMENT "投放国家",
  `platform` COMMENT "平台",
  `all_pay` COMMENT "内购+订阅总收入",
  `all_order` COMMENT "内购收入",
  `pay_net_amt` COMMENT "内购净收入",
  `new_user_pay_net_amt` COMMENT "新增用户内购净收入",
  `all_subscription` COMMENT "订阅收入",
  `all_subscription_net` COMMENT "订阅净收入",
  `new_user_subscription_net` COMMENT "新增用户订阅净收入",
  `new_user_pay` COMMENT "新用户内购收入",
  `new_user_order` COMMENT "新用户内购收入",
  `new_user_subscription` COMMENT "新用户订阅收入",
  `pay_user_count` COMMENT "充值用户数",
  `order_user_count` COMMENT "内购用户数",
  `subscription_user_count` COMMENT "订阅用户数",
  `new_user_pay_count` COMMENT "新增充值用户数",
  `new_user_order_count` COMMENT "新增内购用户数",
  `new_user_subscription_count` COMMENT "新增用订阅户数",
  `all_ad_income` COMMENT "广告总收入",
  `new_ad_income` COMMENT "新用户广告收入",
  `all_ad_income_fix` COMMENT "广告总收入（修正后）",
  `new_ad_income_fix` COMMENT "新用户广告收入（修正后）",
  `active_user_count` COMMENT "活跃用户数",
  `new_user_count` COMMENT "新增用户数",
  `pv` COMMENT "落地页PV",
  `button_clicks` COMMENT "按钮点击次数",
  `spend` COMMENT "总消耗",
  `spend_net` COMMENT "净消耗",
  `clicks` COMMENT "点击数",
  `gross_impressions` COMMENT "总展示数（包括无效展示）",
  `impressions` COMMENT "展示数",
  `update_time` COMMENT "更新时间",
  `all_income` COMMENT "总收入",
  `new_user_income` COMMENT "新用户收入",
  `all_income_fix` COMMENT "总收入（修正后）",
  `new_user_income_fix` COMMENT "新用户收入（修正后）",
  `create_time` COMMENT "创建时间",
  `ver` COMMENT "ck字段，迁移保留",
  `is_del` COMMENT "ck字段，迁移保留"
) AS
SELECT `ads`.`ads_bs_day_report_v3`.`dt`, `ads`.`ads_bs_day_report_v3`.`country_code`, `ads`.`ads_bs_day_report_v3`.`platform`, sum(`ads`.`ads_bs_day_report_v3`.`all_pay`) AS `all_pay`, sum(`ads`.`ads_bs_day_report_v3`.`all_order`) AS `all_order`, sum(`ads`.`ads_bs_day_report_v3`.`pay_net_amt`) AS `pay_net_amt`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_pay_net_amt`) AS `new_user_pay_net_amt`, sum(`ads`.`ads_bs_day_report_v3`.`all_subscription`) AS `all_subscription`, sum(`ads`.`ads_bs_day_report_v3`.`all_subscription_net`) AS `all_subscription_net`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_subscription_net`) AS `new_user_subscription_net`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_order`) AS `new_user_order`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_subscription`) AS `new_user_subscription`, sum(`ads`.`ads_bs_day_report_v3`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`order_user_count`) AS `order_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`ads_bs_day_report_v3`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`ads_bs_day_report_v3`.`new_ad_income`) AS `new_ad_income`, sum(`ads`.`ads_bs_day_report_v3`.`all_ad_income_fix`) AS `all_ad_income_fix`, sum(`ads`.`ads_bs_day_report_v3`.`new_ad_income_fix`) AS `new_ad_income_fix`, sum(`ads`.`ads_bs_day_report_v3`.`active_user_count`) AS `active_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_count`) AS `new_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`pv`) AS `pv`, sum(`ads`.`ads_bs_day_report_v3`.`button_clicks`) AS `button_clicks`, sum(`ads`.`ads_bs_day_report_v3`.`spend`) AS `spend`, sum(`ads`.`ads_bs_day_report_v3`.`spend_net`) AS `spend_net`, sum(`ads`.`ads_bs_day_report_v3`.`clicks`) AS `clicks`, sum(`ads`.`ads_bs_day_report_v3`.`gross_impressions`) AS `gross_impressions`, sum(`ads`.`ads_bs_day_report_v3`.`impressions`) AS `impressions`, max(`ads`.`ads_bs_day_report_v3`.`cost_update_time`) AS `update_time`, (ifnull(sum(`ads`.`ads_bs_day_report_v3`.`all_pay`), 0)) + (ifnull(sum(`ads`.`ads_bs_day_report_v3`.`all_ad_income`), 0)) AS `all_income`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_income`) AS `new_user_income`, (ifnull(sum(`ads`.`ads_bs_day_report_v3`.`all_pay`), 0)) + (ifnull(sum(`ads`.`ads_bs_day_report_v3`.`all_ad_income_fix`), 0)) AS `all_income_fix`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_income_fix`) AS `new_user_income_fix`, now() AS `create_time`, NULL AS `ver`, NULL AS `is_del`
FROM `ads`.`ads_bs_day_report_v3`
GROUP BY `ads`.`ads_bs_day_report_v3`.`dt`, `ads`.`ads_bs_day_report_v3`.`country_code`, `ads`.`ads_bs_day_report_v3`.`platform`;

-- ── ads.ads_bs_platform_day_report_v3_test ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_platform_day_report_v3_test`
(
  `dt` COMMENT "日期",
  `country_code` COMMENT "投放国家",
  `platform` COMMENT "平台",
  `all_pay` COMMENT "内购+订阅总收入",
  `all_order` COMMENT "内购收入",
  `pay_net_amt` COMMENT "内购净收入",
  `all_subscription` COMMENT "订阅收入",
  `all_subscription_net` COMMENT "订阅净收入",
  `new_user_pay` COMMENT "新用户内购收入",
  `new_user_order` COMMENT "新用户内购收入",
  `new_user_subscription` COMMENT "新用户订阅收入",
  `pay_user_count` COMMENT "充值用户数",
  `order_user_count` COMMENT "内购用户数",
  `subscription_user_count` COMMENT "订阅用户数",
  `new_user_pay_count` COMMENT "新增充值用户数",
  `new_user_order_count` COMMENT "新增内购用户数",
  `new_user_subscription_count` COMMENT "新增用订阅户数",
  `all_ad_income` COMMENT "广告总收入",
  `new_ad_income` COMMENT "新用户广告收入",
  `all_ad_income_fix` COMMENT "广告总收入（修正后）",
  `new_ad_income_fix` COMMENT "新用户广告收入（修正后）",
  `active_user_count` COMMENT "活跃用户数",
  `new_user_count` COMMENT "新增用户数",
  `pv` COMMENT "落地页PV",
  `button_clicks` COMMENT "按钮点击次数",
  `spend` COMMENT "总消耗",
  `spend_net` COMMENT "净消耗",
  `clicks` COMMENT "点击数",
  `gross_impressions` COMMENT "总展示数（包括无效展示）",
  `impressions` COMMENT "展示数",
  `update_time` COMMENT "更新时间",
  `all_income` COMMENT "总收入",
  `new_user_income` COMMENT "新用户收入",
  `all_income_fix` COMMENT "总收入（修正后）",
  `new_user_income_fix` COMMENT "新用户收入（修正后）",
  `create_time` COMMENT "创建时间",
  `ver` COMMENT "ck字段，迁移保留",
  `is_del` COMMENT "ck字段，迁移保留"
) AS
SELECT `ads`.`ads_bs_day_report_v3`.`dt`, `ads`.`ads_bs_day_report_v3`.`country_code`, `ads`.`ads_bs_day_report_v3`.`platform`, sum(`ads`.`ads_bs_day_report_v3`.`all_pay`) AS `all_pay`, sum(`ads`.`ads_bs_day_report_v3`.`all_order`) AS `all_order`, sum(`ads`.`ads_bs_day_report_v3`.`pay_net_amt`) AS `pay_net_amt`, sum(`ads`.`ads_bs_day_report_v3`.`all_subscription`) AS `all_subscription`, sum(`ads`.`ads_bs_day_report_v3`.`all_subscription_net`) AS `all_subscription_net`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_order`) AS `new_user_order`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_subscription`) AS `new_user_subscription`, sum(`ads`.`ads_bs_day_report_v3`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`order_user_count`) AS `order_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`ads_bs_day_report_v3`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`ads_bs_day_report_v3`.`new_ad_income`) AS `new_ad_income`, sum(`ads`.`ads_bs_day_report_v3`.`all_ad_income_fix`) AS `all_ad_income_fix`, sum(`ads`.`ads_bs_day_report_v3`.`new_ad_income_fix`) AS `new_ad_income_fix`, sum(`ads`.`ads_bs_day_report_v3`.`active_user_count`) AS `active_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_count`) AS `new_user_count`, sum(`ads`.`ads_bs_day_report_v3`.`pv`) AS `pv`, sum(`ads`.`ads_bs_day_report_v3`.`button_clicks`) AS `button_clicks`, sum(`ads`.`ads_bs_day_report_v3`.`spend`) AS `spend`, sum(`ads`.`ads_bs_day_report_v3`.`spend_net`) AS `spend_net`, sum(`ads`.`ads_bs_day_report_v3`.`clicks`) AS `clicks`, sum(`ads`.`ads_bs_day_report_v3`.`gross_impressions`) AS `gross_impressions`, sum(`ads`.`ads_bs_day_report_v3`.`impressions`) AS `impressions`, max(`ads`.`ads_bs_day_report_v3`.`cost_update_time`) AS `update_time`, (ifnull(sum(`ads`.`ads_bs_day_report_v3`.`all_pay`), 0)) + (ifnull(sum(`ads`.`ads_bs_day_report_v3`.`all_ad_income`), 0)) AS `all_income`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_income`) AS `new_user_income`, (ifnull(sum(`ads`.`ads_bs_day_report_v3`.`all_pay`), 0)) + (ifnull(sum(`ads`.`ads_bs_day_report_v3`.`all_ad_income_fix`), 0)) AS `all_income_fix`, sum(`ads`.`ads_bs_day_report_v3`.`new_user_income_fix`) AS `new_user_income_fix`, now() AS `create_time`, NULL AS `ver`, NULL AS `is_del`
FROM `ads`.`ads_bs_day_report_v3`
GROUP BY `ads`.`ads_bs_day_report_v3`.`dt`, `ads`.`ads_bs_day_report_v3`.`country_code`, `ads`.`ads_bs_day_report_v3`.`platform`;

-- ── ads.ads_bs_platform_day_report_v5 ──────────────────────────────────────
CREATE VIEW `ads`.`ads_bs_platform_day_report_v5`
(
  `dt` COMMENT "日期",
  `country_code` COMMENT "投放国家",
  `platform` COMMENT "平台",
  `all_pay` COMMENT "内购+订阅总收入",
  `all_order` COMMENT "内购收入",
  `pay_net_amt` COMMENT "内购净收入",
  `new_user_pay_net_amt` COMMENT "新增用户内购净收入",
  `all_subscription` COMMENT "订阅收入",
  `all_subscription_net` COMMENT "订阅净收入",
  `new_user_subscription_net` COMMENT "新增用户订阅净收入",
  `new_user_pay` COMMENT "新用户内购收入",
  `new_user_order` COMMENT "新用户内购收入",
  `new_user_subscription` COMMENT "新用户订阅收入",
  `pay_user_count` COMMENT "充值用户数",
  `order_user_count` COMMENT "内购用户数",
  `subscription_user_count` COMMENT "订阅用户数",
  `new_user_pay_count` COMMENT "新增充值用户数",
  `new_user_order_count` COMMENT "新增内购用户数",
  `new_user_subscription_count` COMMENT "新增用订阅户数",
  `all_ad_income` COMMENT "广告总收入",
  `new_ad_income` COMMENT "新用户广告收入",
  `all_ad_income_fix` COMMENT "广告总收入（修正后）",
  `new_ad_income_fix` COMMENT "新用户广告收入（修正后）",
  `active_user_count` COMMENT "活跃用户数",
  `new_user_count` COMMENT "新增用户数",
  `pv` COMMENT "落地页PV",
  `button_clicks` COMMENT "按钮点击次数",
  `spend` COMMENT "总消耗",
  `spend_net` COMMENT "净消耗",
  `clicks` COMMENT "点击数",
  `gross_impressions` COMMENT "总展示数（包括无效展示）",
  `impressions` COMMENT "展示数",
  `update_time` COMMENT "更新时间",
  `all_income` COMMENT "总收入",
  `new_user_income` COMMENT "新用户收入",
  `all_income_fix` COMMENT "总收入（修正后）",
  `new_user_income_fix` COMMENT "新用户收入（修正后）",
  `create_time` COMMENT "创建时间",
  `ver` COMMENT "ck字段，迁移保留",
  `is_del` COMMENT "ck字段，迁移保留"
) AS
SELECT `ads`.`ads_bs_day_report_v5`.`dt`, `ads`.`ads_bs_day_report_v5`.`country_code`, `ads`.`ads_bs_day_report_v5`.`platform`, sum(`ads`.`ads_bs_day_report_v5`.`all_pay`) AS `all_pay`, sum(`ads`.`ads_bs_day_report_v5`.`all_order`) AS `all_order`, sum(`ads`.`ads_bs_day_report_v5`.`pay_net_amt`) AS `pay_net_amt`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_pay_net_amt`) AS `new_user_pay_net_amt`, sum(`ads`.`ads_bs_day_report_v5`.`all_subscription`) AS `all_subscription`, sum(`ads`.`ads_bs_day_report_v5`.`all_subscription_net`) AS `all_subscription_net`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_subscription_net`) AS `new_user_subscription_net`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_pay`) AS `new_user_pay`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_order`) AS `new_user_order`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_subscription`) AS `new_user_subscription`, sum(`ads`.`ads_bs_day_report_v5`.`pay_user_count`) AS `pay_user_count`, sum(`ads`.`ads_bs_day_report_v5`.`order_user_count`) AS `order_user_count`, sum(`ads`.`ads_bs_day_report_v5`.`subscription_user_count`) AS `subscription_user_count`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_pay_count`) AS `new_user_pay_count`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_order_count`) AS `new_user_order_count`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_subscription_count`) AS `new_user_subscription_count`, sum(`ads`.`ads_bs_day_report_v5`.`all_ad_income`) AS `all_ad_income`, sum(`ads`.`ads_bs_day_report_v5`.`new_ad_income`) AS `new_ad_income`, sum(`ads`.`ads_bs_day_report_v5`.`all_ad_income_fix`) AS `all_ad_income_fix`, sum(`ads`.`ads_bs_day_report_v5`.`new_ad_income_fix`) AS `new_ad_income_fix`, sum(`ads`.`ads_bs_day_report_v5`.`active_user_count`) AS `active_user_count`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_count`) AS `new_user_count`, sum(`ads`.`ads_bs_day_report_v5`.`pv`) AS `pv`, sum(`ads`.`ads_bs_day_report_v5`.`button_clicks`) AS `button_clicks`, sum(`ads`.`ads_bs_day_report_v5`.`spend`) AS `spend`, sum(`ads`.`ads_bs_day_report_v5`.`spend_net`) AS `spend_net`, sum(`ads`.`ads_bs_day_report_v5`.`clicks`) AS `clicks`, sum(`ads`.`ads_bs_day_report_v5`.`gross_impressions`) AS `gross_impressions`, sum(`ads`.`ads_bs_day_report_v5`.`impressions`) AS `impressions`, max(`ads`.`ads_bs_day_report_v5`.`cost_update_time`) AS `update_time`, (ifnull(sum(`ads`.`ads_bs_day_report_v5`.`all_pay`), 0)) + (ifnull(sum(`ads`.`ads_bs_day_report_v5`.`all_ad_income`), 0)) AS `all_income`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_income`) AS `new_user_income`, (ifnull(sum(`ads`.`ads_bs_day_report_v5`.`all_pay`), 0)) + (ifnull(sum(`ads`.`ads_bs_day_report_v5`.`all_ad_income_fix`), 0)) AS `all_income_fix`, sum(`ads`.`ads_bs_day_report_v5`.`new_user_income_fix`) AS `new_user_income_fix`, max(`ads`.`ads_bs_day_report_v5`.`create_time`) AS `create_time`, NULL AS `ver`, NULL AS `is_del`
FROM `ads`.`ads_bs_day_report_v5`
GROUP BY `ads`.`ads_bs_day_report_v5`.`dt`, `ads`.`ads_bs_day_report_v5`.`country_code`, `ads`.`ads_bs_day_report_v5`.`platform`;

-- ── ads.ads_interface_short_play_data_1d_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_interface_short_play_data_1d_view`
(
  `stat_date` COMMENT "统计日期",
  `drama_id` COMMENT "短剧code",
  `drama_name` COMMENT "短剧name",
  `first_launch_time` COMMENT "首次投放时间（查看规则：取该短剧在任一平台的首次上架时间，精确到时分秒）",
  `continuous_launch_days` COMMENT "持续投放天数",
  `paid_checkpoint_chapter_info` COMMENT "付费卡点信息，最大免费集数",
  `recharge_amount` COMMENT "充值金额（单位：元）小数点精确到两位",
  `launch_consumption` COMMENT "投放消耗金额（单位：元）小数点精确到两位",
  `recharge_order_count` COMMENT "充值订单数",
  `paying_users_count` COMMENT "充值人数（付费 UV）",
  `viewer_count` COMMENT "进入播放器人数",
  `repeat_paying_uv` COMMENT "复冲 UV（单剧有过两次以上充值的用户数）",
  `paywall_count` COMMENT "付费墙展示 UV",
  `paywall_rate` COMMENT "到墙率（付费墙展示 UV/观看人数）小数点精确到两位",
  `recharge_rate` COMMENT "充值率（充值人数/观看人数）小数点精确到两位",
  `arpu` COMMENT "Arpu（充值金额/观看人数）小数点精确到两位",
  `arppu` COMMENT "Arppu（充值金额/充值人数）小数点精确到两位",
  `chapter_completion_rate` COMMENT "by章节完播率",
  `chapter_bounce_rate` COMMENT "by章节跳出率",
  `material_quantity` COMMENT "素材量（个）",
  `ad_plan_quantity` COMMENT "广告计划量（个）",
  `new_amt` COMMENT "剧归因用户的充值金额",
  `match_unt` COMMENT "归因成功的下载用户数",
  `roi` COMMENT "ROI(该剧归因用户的充值金额/投放成本)",
  `cpi` COMMENT "CPI（投放成本/归因成功的下载用户数）小数点精确到两位",
  `paid_cpa` COMMENT "付费CPA（投放成本/充值人数）小数点精确到两位",
  `etl_tm` COMMENT "清洗时间"
) AS
SELECT `ads`.`ads_interface_short_play_data_1d`.`stat_date`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`drama_id`, 0) AS `drama_id`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`drama_name`, '无') AS `drama_name`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`first_launch_time`, '9999-12-31 23:59:59') AS `first_launch_time`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`continuous_launch_days`, 0) AS `continuous_launch_days`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`paid_checkpoint_chapter_info`, 0) AS `paid_checkpoint_chapter_info`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`recharge_amount` AS DECIMAL128(20,2)), 0) AS `recharge_amount`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`launch_consumption` AS DECIMAL128(20,2)), 0) AS `launch_consumption`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`recharge_order_count`, 0) AS `recharge_order_count`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`paying_users_count`)) AS INT) AS `paying_users_count`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`viewer_count`)) AS INT) AS `viewer_count`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`repeat_paying_uv`)) AS INT) AS `repeat_paying_uv`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`paywall_count`)) AS INT) AS `paywall_count`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`paywall_rate` AS DECIMAL128(20,2)), 0) AS `paywall_rate`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`recharge_rate` AS DECIMAL128(20,2)), 0) AS `recharge_rate`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`arpu` AS DECIMAL128(20,2)), 0) AS `arpu`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`arppu` AS DECIMAL128(20,2)), 0) AS `arppu`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`chapter_completion_rate` AS DECIMAL128(20,2)), 0) AS `chapter_completion_rate`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`chapter_bounce_rate` AS DECIMAL128(20,2)), 0) AS `chapter_bounce_rate`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`material_quantity`)) AS INT) AS `material_quantity`, ifnull(`ads`.`ads_interface_short_play_data_1d`.`ad_plan_quantity`, 0) AS `ad_plan_quantity`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`new_amt` AS DECIMAL128(20,2)), 0) AS `new_amt`, CAST((bitmap_count(`ads`.`ads_interface_short_play_data_1d`.`match_unt`)) AS INT) AS `match_unt`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`roi` AS DECIMAL128(20,2)), 0) AS `roi`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`cpi` AS DECIMAL128(20,2)), 0) AS `cpi`, ifnull(CAST(`ads`.`ads_interface_short_play_data_1d`.`paid_cpa` AS DECIMAL128(20,2)), 0) AS `paid_cpa`, `ads`.`ads_interface_short_play_data_1d`.`etl_tm`
FROM `ads`.`ads_interface_short_play_data_1d`;

-- ── ads.ads_product_user_behavior_view ──────────────────────────────────────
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

-- ── ads.ads_short_play_id_info_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_short_play_id_info_view`
(
  `short_play_id`,
  `short_play_code`,
  `short_play_name`,
  `language_code`,
  `language_name`,
  `fst_language_code`,
  `fst_language_name`,
  `completion_status`,
  `release_status`,
  `total_episodes`,
  `recommend_content`,
  `summary`,
  `level`,
  `release_time`,
  `cover_id`,
  `create_by`,
  `create_time`,
  `update_by`,
  `update_time`,
  `un_lock_num`,
  `drama_update_time`,
  `collect_num`,
  `update_episode`,
  `short_play_name_alias`,
  `short_play_type`,
  `is_use_subtitle`,
  `is_auth_agent`,
  `class_id`,
  `sub_class_id`,
  `class_name`,
  `sub_class_name`,
  `ver`,
  `content_type`,
  `copyright`,
  `origin_release_time`,
  `pub_time`,
  `horizontal_cover_id`,
  `short_play_business`,
  `short_play_screenwriter`,
  `short_play_chief_editor_of`,
  `short_play_chief_editor_of_z`,
  `short_play_content_team`,
  `label_id`,
  `label_name`,
  `etl_tm`
) AS
SELECT `dim`.`dim_short_play_id_info`.`short_play_id`, `dim`.`dim_short_play_id_info`.`short_play_code`, `dim`.`dim_short_play_id_info`.`short_play_name`, `dim`.`dim_short_play_id_info`.`language_code`, `dim`.`dim_short_play_id_info`.`language_name`, `dim`.`dim_short_play_id_info`.`fst_language_code`, `dim`.`dim_short_play_id_info`.`fst_language_name`, `dim`.`dim_short_play_id_info`.`completion_status`, `dim`.`dim_short_play_id_info`.`release_status`, `dim`.`dim_short_play_id_info`.`total_episodes`, `dim`.`dim_short_play_id_info`.`recommend_content`, `dim`.`dim_short_play_id_info`.`summary`, `dim`.`dim_short_play_id_info`.`level`, `dim`.`dim_short_play_id_info`.`release_time`, `dim`.`dim_short_play_id_info`.`cover_id`, `dim`.`dim_short_play_id_info`.`create_by`, `dim`.`dim_short_play_id_info`.`create_time`, `dim`.`dim_short_play_id_info`.`update_by`, `dim`.`dim_short_play_id_info`.`update_time`, `dim`.`dim_short_play_id_info`.`un_lock_num`, `dim`.`dim_short_play_id_info`.`drama_update_time`, `dim`.`dim_short_play_id_info`.`collect_num`, `dim`.`dim_short_play_id_info`.`update_episode`, `dim`.`dim_short_play_id_info`.`short_play_name_alias`, `dim`.`dim_short_play_id_info`.`short_play_type`, `dim`.`dim_short_play_id_info`.`is_use_subtitle`, `dim`.`dim_short_play_id_info`.`is_auth_agent`, `dim`.`dim_short_play_id_info`.`class_id`, `dim`.`dim_short_play_id_info`.`sub_class_id`, `dim`.`dim_short_play_id_info`.`class_name`, `dim`.`dim_short_play_id_info`.`sub_class_name`, `dim`.`dim_short_play_id_info`.`ver`, `dim`.`dim_short_play_id_info`.`content_type`, `dim`.`dim_short_play_id_info`.`copyright`, `dim`.`dim_short_play_id_info`.`origin_release_time`, `dim`.`dim_short_play_id_info`.`pub_time`, `dim`.`dim_short_play_id_info`.`horizontal_cover_id`, `dim`.`dim_short_play_id_info`.`short_play_business`, `dim`.`dim_short_play_id_info`.`short_play_screenwriter`, `dim`.`dim_short_play_id_info`.`short_play_chief_editor_of`, `dim`.`dim_short_play_id_info`.`short_play_chief_editor_of_z`, `dim`.`dim_short_play_id_info`.`short_play_content_team`, `dim`.`dim_short_play_id_info`.`label_id`, `dim`.`dim_short_play_id_info`.`label_name`, `dim`.`dim_short_play_id_info`.`etl_tm`
FROM `dim`.`dim_short_play_id_info`;

-- ── ads.ads_sys_country_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_sys_country_view`
(
  `id` COMMENT "主键id",
  `country_code` COMMENT "国家编号",
  `country_code_3` COMMENT "国家3位编号",
  `country_numeric_code` COMMENT "国家数字编号",
  `country_name` COMMENT "国家名称",
  `country_name_cn` COMMENT "国家名称中文",
  `city` COMMENT "主要城市、首都",
  `currency_code` COMMENT "币种",
  `language_name` COMMENT "主要语言",
  `latitude` COMMENT "维度",
  `longitude` COMMENT "经度",
  `region` COMMENT "归属区域(七大洲)",
  `region_sub` COMMENT "细分归属区域",
  `region_my` COMMENT "自定义归属区域",
  `calling_code` COMMENT "呼叫号码",
  `region_my_id` COMMENT "归属大洲的id（自定义用参数）",
  `location_id` COMMENT "谷歌campaign的locationId"
) AS
SELECT `ods`.`ods_sys_country`.`id`, `ods`.`ods_sys_country`.`country_code`, `ods`.`ods_sys_country`.`country_code_3`, `ods`.`ods_sys_country`.`country_numeric_code`, `ods`.`ods_sys_country`.`country_name`, `ods`.`ods_sys_country`.`country_name_cn`, `ods`.`ods_sys_country`.`city`, `ods`.`ods_sys_country`.`currency_code`, `ods`.`ods_sys_country`.`language_name`, `ods`.`ods_sys_country`.`latitude`, `ods`.`ods_sys_country`.`longitude`, `ods`.`ods_sys_country`.`region`, `ods`.`ods_sys_country`.`region_sub`, `ods`.`ods_sys_country`.`region_my`, `ods`.`ods_sys_country`.`calling_code`, `ods`.`ods_sys_country`.`region_my_id`, `ods`.`ods_sys_country`.`location_id`
FROM `ods`.`ods_sys_country`;

-- ── ads.ads_trade_user_first_activity_1d_view ──────────────────────────────────────
CREATE VIEW `ads`.`ads_trade_user_first_activity_1d_view`
(
  `dt` COMMENT "统计日期",
  `md5_key` COMMENT "md5_key",
  `type` COMMENT "类型,1内购，2 订阅",
  `user_id` COMMENT "用户id",
  `activity_id` COMMENT "活动id",
  `activity_name` COMMENT "活动名称",
  `country_code` COMMENT "国家code",
  `app_language` COMMENT "语言",
  `platform` COMMENT "设备",
  `app_version` COMMENT "app版本",
  `sku_id` COMMENT "sku_id",
  `product_id` COMMENT "产品_id",
  `product_name` COMMENT "商品名称",
  `resource_bit_id` COMMENT "资源id",
  `scene` COMMENT "场景",
  `audiences_ids` COMMENT "受众id",
  `offer_id` COMMENT "优惠_id",
  `order_no` COMMENT "订单号",
  `first_subscription` COMMENT "内购0，首订1，续订2",
  `first_subscription_order_no` COMMENT "首订订单号",
  `pay_cnt` COMMENT "付费次数",
  `pay_amt` COMMENT "付费金额",
  `etl_tm` COMMENT "清洗时间"
) AS
SELECT `dws`.`dws_trade_user_first_activity_1d`.`dt`, `dws`.`dws_trade_user_first_activity_1d`.`md5_key`, `dws`.`dws_trade_user_first_activity_1d`.`type`, `dws`.`dws_trade_user_first_activity_1d`.`user_id`, `dws`.`dws_trade_user_first_activity_1d`.`activity_id`, `dws`.`dws_trade_user_first_activity_1d`.`activity_name`, `dws`.`dws_trade_user_first_activity_1d`.`country_code`, `dws`.`dws_trade_user_first_activity_1d`.`app_language`, `dws`.`dws_trade_user_first_activity_1d`.`platform`, `dws`.`dws_trade_user_first_activity_1d`.`app_version`, `dws`.`dws_trade_user_first_activity_1d`.`sku_id`, `dws`.`dws_trade_user_first_activity_1d`.`product_id`, `dws`.`dws_trade_user_first_activity_1d`.`product_name`, `dws`.`dws_trade_user_first_activity_1d`.`resource_bit_id`, `dws`.`dws_trade_user_first_activity_1d`.`scene`, `dws`.`dws_trade_user_first_activity_1d`.`audiences_ids`, `dws`.`dws_trade_user_first_activity_1d`.`offer_id`, `dws`.`dws_trade_user_first_activity_1d`.`order_no`, `dws`.`dws_trade_user_first_activity_1d`.`first_subscription`, `dws`.`dws_trade_user_first_activity_1d`.`first_subscription_order_no`, `dws`.`dws_trade_user_first_activity_1d`.`pay_cnt`, `dws`.`dws_trade_user_first_activity_1d`.`pay_amt`, `dws`.`dws_trade_user_first_activity_1d`.`etl_tm`
FROM `dws`.`dws_trade_user_first_activity_1d`;

-- ── dim.dim_bs_app_report_view ──────────────────────────────────────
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

-- ── dim.dim_bs_country_timezone_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_bs_country_timezone_view`
(
  `id` COMMENT "主键id",
  `abbr_name` COMMENT "简称",
  `time_zone` COMMENT "时区代码",
  `country_code_3` COMMENT "3位的国家简称",
  `country_name_cn` COMMENT "国家中文名称",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注"
) AS
SELECT `ods`.`ods_bs_country_timezone`.`id`, `ods`.`ods_bs_country_timezone`.`abbr_name`, `ods`.`ods_bs_country_timezone`.`time_zone`, `ods`.`ods_bs_country_timezone`.`country_code_3`, `ods`.`ods_bs_country_timezone`.`country_name_cn`, `ods`.`ods_bs_country_timezone`.`create_by`, hours_add(`ods`.`ods_bs_country_timezone`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_country_timezone`.`update_by`, hours_add(`ods`.`ods_bs_country_timezone`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_country_timezone`.`remark`
FROM `ods`.`ods_bs_country_timezone`;

-- ── dim.dim_bs_marketing_points_config_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_bs_marketing_points_config_view`
(
  `id` COMMENT "配置主键，与流水 points_config_id 关联",
  `create_time` COMMENT "创建时间(UTC+8)",
  `create_by` COMMENT "创建人",
  `update_time` COMMENT "更新时间(UTC+8)",
  `update_by` COMMENT "修改人",
  `marketing_link_id` COMMENT "自定义营销活动/落地页ID",
  `point_type` COMMENT "积分大类：0机器人加分 1用户活跃 2完成任务 3观看激励 4开通续费VIP 5内购充值",
  `sub_point_type` COMMENT "积分条件子类型(与ODS COMMENT一致)",
  `point_variable_int` COMMENT "积分参数转BIGINT，与流水 point_variable 对齐",
  `point_variable_raw` COMMENT "积分参数ODS原文字段",
  `config_points_value` COMMENT "规则配置的积分值",
  `upper_limit_switch` COMMENT "单日积分上限开关 0关 1开",
  `upper_limit_value` COMMENT "单日积分上限值",
  `point_type_name` COMMENT "积分大类中文释义",
  `sub_point_type_name` COMMENT "积分子类中文释义",
  `ml_link_title` COMMENT "营销链接标题(来自 dim_mg_marketing_link)",
  `ml_page_title` COMMENT "落地页标题",
  `ml_link_url` COMMENT "链接URL",
  `ml_language` COMMENT "语言",
  `ml_status` COMMENT "链接状态",
  `ml_share_main_title` COMMENT "分享主标题",
  `ml_share_sub_title` COMMENT "分享副标题",
  `ml_snow_id` COMMENT "营销链接 snow_id"
) AS
SELECT `ods`.`c`.`id`, hours_add(`ods`.`c`.`create_time`, 8) AS `create_time`, `ods`.`c`.`create_by`, hours_add(`ods`.`c`.`update_time`, 8) AS `update_time`, `ods`.`c`.`update_by`, `ods`.`c`.`marketing_link_id`, `ods`.`c`.`point_type`, `ods`.`c`.`sub_point_type`, CAST((trim(`ods`.`c`.`point_variable`)) AS BIGINT) AS `point_variable_int`, `ods`.`c`.`point_variable` AS `point_variable_raw`, `ods`.`c`.`points_value` AS `config_points_value`, `ods`.`c`.`upper_limit_switch`, `ods`.`c`.`upper_limit_value`, CASE `ods`.`c`.`point_type` WHEN 0 THEN '机器人加分' WHEN 1 THEN '用户活跃' WHEN 2 THEN '完成任务' WHEN 3 THEN '观看激励' WHEN 4 THEN '开通续费VIP' WHEN 5 THEN '内购充值' ELSE '其他' END AS `point_type_name`, CASE `ods`.`c`.`sub_point_type` WHEN 0 THEN '机器人固定加分' WHEN 1 THEN '机器人超出指定排名加分' WHEN 101 THEN '每日签到' WHEN 102 THEN '点赞收藏剧集' WHEN 201 THEN '完成新手任务' WHEN 202 THEN '完成全部每日任务' WHEN 301 THEN '观看指定短剧10集' WHEN 302 THEN '观看剧集数' WHEN 303 THEN '观看整部剧' WHEN 401 THEN '周卡' WHEN 402 THEN '月卡' WHEN 403 THEN '年卡' WHEN 501 THEN '内购商品按支付金额' ELSE (concat('未知_', CAST(`ods`.`c`.`sub_point_type` AS VARCHAR))) END AS `sub_point_type_name`, `dim`.`ml`.`link_title` AS `ml_link_title`, `dim`.`ml`.`page_title` AS `ml_page_title`, `dim`.`ml`.`link_url` AS `ml_link_url`, `dim`.`ml`.`language` AS `ml_language`, `dim`.`ml`.`status` AS `ml_status`, `dim`.`ml`.`share_main_title` AS `ml_share_main_title`, `dim`.`ml`.`share_sub_title` AS `ml_share_sub_title`, `dim`.`ml`.`snow_id` AS `ml_snow_id`
FROM `ods`.`ods_bs_marketing_points_config` AS `c` LEFT OUTER JOIN `dim`.`dim_mg_marketing_link_view` AS `ml` ON `ods`.`c`.`marketing_link_id` = `dim`.`ml`.`id`
WHERE (ifnull(`ods`.`c`.`del_flag`, 0)) = 0;

-- ── dim.dim_bs_promotion_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_bs_promotion_view`
(
  `id`,
  `team_id`,
  `campaign_id`,
  `campaign_name`,
  `link_url`,
  `short_play_code`,
  `create_time`
) AS
SELECT `ods`.`ods_bs_promotion`.`id`, `ods`.`ods_bs_promotion`.`team_id`, `ods`.`ods_bs_promotion`.`campaign_id`, `ods`.`ods_bs_promotion`.`campaign_name`, `ods`.`ods_bs_promotion`.`link_url`, `ods`.`ods_bs_promotion`.`short_play_code`, hours_add(`ods`.`ods_bs_promotion`.`create_time`, 8) AS `create_time`
FROM `ods`.`ods_bs_promotion`;

-- ── dim.dim_bs_user_config_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_bs_user_config_view`
(
  `id` COMMENT "ID主键",
  `user_id` COMMENT "用户id",
  `auto_unlock` COMMENT "是否自动解锁 0 否； 1 是",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "修改时间",
  `language_code` COMMENT "语言简称代码",
  `tripartite_pay_switch` COMMENT "三方支付渠道开关,1表示开启，0或者null表示未开启",
  `sys_language_code` COMMENT "客户端系统语言",
  `renew_status` COMMENT "续订状态 0，表示当前取消连续订阅，1为当前正常连续订阅中",
  `renew_time` COMMENT "续订状态更新时间"
) AS
SELECT `ods`.`ods_bs_user_config`.`id`, `ods`.`ods_bs_user_config`.`user_id`, `ods`.`ods_bs_user_config`.`auto_unlock`, hours_add(`ods`.`ods_bs_user_config`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_bs_user_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_user_config`.`language_code`, `ods`.`ods_bs_user_config`.`tripartite_pay_switch`, `ods`.`ods_bs_user_config`.`sys_language_code`, `ods`.`ods_bs_user_config`.`renew_status`, hours_add(`ods`.`ods_bs_user_config`.`renew_time`, 8) AS `renew_time`
FROM `ods`.`ods_bs_user_config`;

-- ── dim.dim_channel_fee_config_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_channel_fee_config_view`
(
  `id` COMMENT "ID主键",
  `channel` COMMENT "渠道  通道费：1：GooglePlay 2.AppStore 
返点比例：1.TikTok 2.FaceBook",
  `channel_type` COMMENT "渠道类型 1：返点比例 2：通道费",
  `rate` COMMENT "返点比例/通道费",
  `start_time` COMMENT "开始时间（毫秒）时间戳",
  `end_time` COMMENT "结束时间（毫秒）时间戳",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_channel_fee_config`.`id`, `ods`.`ods_mg_channel_fee_config`.`channel`, `ods`.`ods_mg_channel_fee_config`.`channel_type`, `ods`.`ods_mg_channel_fee_config`.`rate`, from_unixtime(`ods`.`ods_mg_channel_fee_config`.`start_time` / 1000) AS `start_time`, from_unixtime(`ods`.`ods_mg_channel_fee_config`.`end_time` / 1000) AS `end_time`, `ods`.`ods_mg_channel_fee_config`.`create_by`, hours_add(`ods`.`ods_mg_channel_fee_config`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_channel_fee_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_channel_fee_config`.`update_by`, `ods`.`ods_mg_channel_fee_config`.`del_flag`
FROM `ods`.`ods_mg_channel_fee_config`
WHERE `ods`.`ods_mg_channel_fee_config`.`del_flag` = 0;

-- ── dim.dim_default_config_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_default_config_view`
(
  `id` COMMENT "主键ID",
  `config_type` COMMENT "配置名",
  `config_name` COMMENT "配置中文名",
  `config_explain` COMMENT "配置解释",
  `config_value` COMMENT "配置值",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `enable` COMMENT "是否启用(0禁用，1启用)"
) AS
SELECT `ods`.`ods_mg_default_config`.`id`, `ods`.`ods_mg_default_config`.`config_type`, `ods`.`ods_mg_default_config`.`config_name`, `ods`.`ods_mg_default_config`.`config_explain`, `ods`.`ods_mg_default_config`.`config_value`, `ods`.`ods_mg_default_config`.`create_by`, hours_add(`ods`.`ods_mg_default_config`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_default_config`.`update_by`, hours_add(`ods`.`ods_mg_default_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_default_config`.`remark`, `ods`.`ods_mg_default_config`.`enable`
FROM `ods`.`ods_mg_default_config`;

-- ── dim.dim_inapp_sku_product_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_inapp_sku_product_view`
(
  `product_id` COMMENT "商品id",
  `product_name` COMMENT "商品名称",
  `recharge` COMMENT "充值金额",
  `recharge_value` COMMENT "充值数值",
  `coins` COMMENT "金币数",
  `give_coins` COMMENT "赠送coins",
  `give_count` COMMENT "赠送次数",
  `gp_sku_id` COMMENT "GP商店 SKU ID",
  `ios_sku_id` COMMENT "OS商店 SKU ID"
) AS
SELECT `ods`.`ods_mg_sku_product`.`id` AS `product_id`, `ods`.`ods_mg_sku_product`.`product_name`, `ods`.`ods_mg_sku_product`.`recharge`, `ods`.`ods_mg_sku_product`.`recharge_value`, `ods`.`ods_mg_sku_product`.`coins`, `ods`.`ods_mg_sku_product`.`give_coins`, `ods`.`ods_mg_sku_product`.`give_count`, `ods`.`ods_mg_sku_product`.`gp_sku_id`, `ods`.`ods_mg_sku_product`.`ios_sku_id`
FROM `ods`.`ods_mg_sku_product`;

-- ── dim.dim_mg_audiences_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_audiences_view`
(
  `id` COMMENT "受众id（主键id）",
  `audiences_name` COMMENT "受众名称",
  `audiences_specification` COMMENT "受众特征,它是一个list的json串，对应的属性有：audiencesCondition:条件，audiencesLogicalSymbol:逻辑符号，audiencesContent:值内容，audiencesUnit:单位;商业行为用户:0-既不是广告用户，也不是付费用户，1-广告用户，2-付费用户，3-混合用户;设备类型:0-全选,1-安卓,2-ios",
  `real_time_flag` COMMENT "实时标识，1-非实时，2-实时",
  `estimate_person_num` COMMENT "预估人数",
  `rfm_flag` COMMENT "rfm受众规则标识，0-否，1-是",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `create_by` COMMENT "新增者",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_audiences`.`id`, `ods`.`ods_mg_audiences`.`audiences_name`, `ods`.`ods_mg_audiences`.`audiences_specification`, `ods`.`ods_mg_audiences`.`real_time_flag`, `ods`.`ods_mg_audiences`.`estimate_person_num`, `ods`.`ods_mg_audiences`.`rfm_flag`, `ods`.`ods_mg_audiences`.`create_time`, `ods`.`ods_mg_audiences`.`update_time`, `ods`.`ods_mg_audiences`.`create_by`, `ods`.`ods_mg_audiences`.`update_by`, `ods`.`ods_mg_audiences`.`del_flag`
FROM `ods`.`ods_mg_audiences`;

-- ── dim.dim_mg_campaign_info_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_campaign_info_view`
(
  `id` COMMENT "主键id",
  `campaign_id` COMMENT "投放id",
  `campaign_name` COMMENT "投放名称",
  `app` COMMENT "产品",
  `channel` COMMENT "渠道",
  `invest` COMMENT "投放方式",
  `platform` COMMENT "系统",
  `optimizer` COMMENT "优化师",
  `cdate` COMMENT "日期",
  `short_play_id` COMMENT "短剧id",
  `short_play_code` COMMENT "短剧编号",
  `unlock_type` COMMENT "结算类型",
  `lock_begin` COMMENT "付费卡点",
  `episode_price` COMMENT "单集价格",
  `feesku` COMMENT "sku模板",
  `customize` COMMENT "自定义（campaignName最后的other数据）",
  `remark` COMMENT "备注",
  `ad_switch` COMMENT "广告开关 0为关/1为开",
  `account_id` COMMENT "广告账号ID",
  `source_code` COMMENT "来源",
  `operation_status` COMMENT "系列操作状态：1.启用，2.禁用",
  `campaign_create_time` COMMENT "系列创建时间",
  `campaign_status` COMMENT "campaign状态",
  `campaign_update_time` COMMENT "系列修改时间",
  `start_time` COMMENT "投放开始时间",
  `advertising_status` COMMENT "投放状态(1.投放中,2.关停,3.已排期,4.其他)",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_campaign`.`id`, `ods`.`ods_mg_campaign`.`campaign_id`, `ods`.`ods_mg_campaign`.`campaign_name`, `ods`.`ods_mg_campaign`.`app`, `ods`.`ods_mg_campaign`.`channel`, `ods`.`ods_mg_campaign`.`invest`, lower(`ods`.`ods_mg_campaign`.`system`) AS `platform`, `ods`.`ods_mg_campaign`.`optimizer`, `ods`.`ods_mg_campaign`.`cdate`, `ods`.`ods_mg_campaign`.`short_play_id`, `ods`.`ods_mg_campaign`.`short_play_code`, `ods`.`ods_mg_campaign`.`unlock_type`, `ods`.`ods_mg_campaign`.`lock_begin`, `ods`.`ods_mg_campaign`.`episode_price`, `ods`.`ods_mg_campaign`.`feesku`, `ods`.`ods_mg_campaign`.`customize`, `ods`.`ods_mg_campaign`.`remark`, `ods`.`ods_mg_campaign`.`ad_switch`, `ods`.`ods_mg_campaign`.`account_id`, `ods`.`ods_mg_campaign`.`source_code`, `ods`.`ods_mg_campaign`.`operation_status`, hours_add(`ods`.`ods_mg_campaign`.`campaign_create_time`, 8) AS `campaign_create_time`, `ods`.`ods_mg_campaign`.`campaign_status`, hours_add(`ods`.`ods_mg_campaign`.`campaign_update_time`, 8) AS `campaign_update_time`, hours_add(`ods`.`ods_mg_campaign`.`start_time`, 8) AS `start_time`, `ods`.`ods_mg_campaign`.`advertising_status`, `ods`.`ods_mg_campaign`.`create_by`, hours_add(`ods`.`ods_mg_campaign`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_campaign`.`update_by`, hours_add(`ods`.`ods_mg_campaign`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_campaign`.`del_flag`
FROM `ods`.`ods_mg_campaign`;

-- ── dim.dim_mg_coupon_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_coupon_view`
(
  `id` COMMENT "主键id",
  `coupon_type` COMMENT "卷类型 1:剧卷 2:订阅券",
  `coupon_name` COMMENT "卷名称",
  `validity_type` COMMENT "有效期类型 1：小时 2： 天",
  `validity_period` COMMENT "有效期",
  `short_play_id` COMMENT "短剧id",
  `android_product_id` COMMENT "安卓：商品ID mg_sku_product的id 或 mg_subscription_product ID",
  `ios_product_id` COMMENT "苹果：商品ID mg_sku_product的id 或 mg_subscription_product ID",
  `android_product_price` COMMENT "安卓：划线价格",
  `ios_product_price` COMMENT "苹果：划线价格",
  `android_discount_rate` COMMENT "安卓：优惠力度",
  `ios_discount_rate` COMMENT "苹果：优惠力度",
  `guide_text` COMMENT "引导文案",
  `status` COMMENT "是否显示 1 开启 0 关闭",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_coupon`.`id`, `ods`.`ods_mg_coupon`.`coupon_type`, `ods`.`ods_mg_coupon`.`coupon_name`, `ods`.`ods_mg_coupon`.`validity_type`, `ods`.`ods_mg_coupon`.`validity_period`, `ods`.`ods_mg_coupon`.`short_play_id`, `ods`.`ods_mg_coupon`.`android_product_id`, `ods`.`ods_mg_coupon`.`ios_product_id`, `ods`.`ods_mg_coupon`.`android_product_price`, `ods`.`ods_mg_coupon`.`ios_product_price`, `ods`.`ods_mg_coupon`.`android_discount_rate`, `ods`.`ods_mg_coupon`.`ios_discount_rate`, `ods`.`ods_mg_coupon`.`guide_text`, `ods`.`ods_mg_coupon`.`status`, `ods`.`ods_mg_coupon`.`create_by`, hours_add(`ods`.`ods_mg_coupon`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_coupon`.`update_by`, hours_add(`ods`.`ods_mg_coupon`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_coupon`.`del_flag`
FROM `ods`.`ods_mg_coupon`
WHERE `ods`.`ods_mg_coupon`.`del_flag` = 0;

-- ── dim.dim_mg_distribution_team_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_distribution_team_view`
(
  `id`,
  `team_id`,
  `name`,
  `alias`,
  `contact`,
  `phone`,
  `email`,
  `return_cycle`,
  `ip_white_list`,
  `notice_url`,
  `remark`,
  `secret_key`,
  `team_status`,
  `create_by`,
  `update_by`,
  `create_time`,
  `update_time`,
  `del_flag`
) AS
SELECT `ods`.`ods_mg_distribution_team`.`id`, `ods`.`ods_mg_distribution_team`.`team_id`, `ods`.`ods_mg_distribution_team`.`name`, `ods`.`ods_mg_distribution_team`.`alias`, `ods`.`ods_mg_distribution_team`.`contact`, `ods`.`ods_mg_distribution_team`.`phone`, `ods`.`ods_mg_distribution_team`.`email`, `ods`.`ods_mg_distribution_team`.`return_cycle`, `ods`.`ods_mg_distribution_team`.`ip_white_list`, `ods`.`ods_mg_distribution_team`.`notice_url`, `ods`.`ods_mg_distribution_team`.`remark`, `ods`.`ods_mg_distribution_team`.`secret_key`, `ods`.`ods_mg_distribution_team`.`team_status`, `ods`.`ods_mg_distribution_team`.`create_by`, `ods`.`ods_mg_distribution_team`.`update_by`, hours_add(`ods`.`ods_mg_distribution_team`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_distribution_team`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_distribution_team`.`del_flag`
FROM `ods`.`ods_mg_distribution_team`
WHERE `ods`.`ods_mg_distribution_team`.`del_flag` = 0;

-- ── dim.dim_mg_link_generation_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_link_generation_view`
(
  `id` COMMENT "主键id",
  `link_title` COMMENT "链接标题",
  `page_title` COMMENT "页面标题",
  `show_type` COMMENT "展示类型 FULL-全屏 HALF-半屏 INLINE-内嵌",
  `link_status` COMMENT "状态 0-禁用 1-启用",
  `link_address` COMMENT "链接地址",
  `content` COMMENT "内容",
  `link_id` COMMENT "链接ID（雪花ID）",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_link_generation`.`id`, `ods`.`ods_mg_link_generation`.`link_title`, `ods`.`ods_mg_link_generation`.`page_title`, `ods`.`ods_mg_link_generation`.`show_type`, `ods`.`ods_mg_link_generation`.`link_status`, `ods`.`ods_mg_link_generation`.`link_address`, `ods`.`ods_mg_link_generation`.`content`, `ods`.`ods_mg_link_generation`.`link_id`, `ods`.`ods_mg_link_generation`.`create_by`, `ods`.`ods_mg_link_generation`.`create_time`, `ods`.`ods_mg_link_generation`.`update_time`, `ods`.`ods_mg_link_generation`.`update_by`, `ods`.`ods_mg_link_generation`.`del_flag`
FROM `ods`.`ods_mg_link_generation`
WHERE `ods`.`ods_mg_link_generation`.`del_flag` = 0;

-- ── dim.dim_mg_marketing_campaign_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_marketing_campaign_view`
(
  `id`,
  `campaign_name` COMMENT "活动名称",
  `language_code` COMMENT "语言",
  `link_url` COMMENT "活动链接",
  `link_id` COMMENT "活动链接ID,此Id为雪花生成",
  `background_pic_url` COMMENT "活动背景图",
  `commodity_type` COMMENT "商品模块，1：sku商品，2：订阅商品",
  `sku_commodity_title` COMMENT "sku商品模块标题",
  `sku_commodity_pic_url` COMMENT "sku商品底图",
  `subscription_commodity_title` COMMENT "订阅商品模块标题",
  `subscription_commodity_pic_url` COMMENT "订阅商品底图",
  `explanation_up_color` COMMENT "活动说明（上）背景颜色",
  `explanation_down_color` COMMENT "活动说明（下）背景颜色",
  `help_link` COMMENT "帮助链接",
  `explanation` COMMENT "活动说明",
  `sku_commodity_param` COMMENT "sku参数配置,它是一个json串，对应的属性有:模块标题文字颜色-modelTitleColor,商品说明文字颜色-productExplainColor,角标文字颜色-subscriptColor,角标左颜色-subscriptLeftColor,角标右颜色-subscriptRightColor,按钮颜色-buttonColor,商品上颜色-productUpColor,商品下颜色-productDownColor",
  `subscription_commodity_param` COMMENT "订阅参数配置,它是一个json串，对应的属性有:模块标题文字颜色-modelTitleColor,商品标题文字颜色-productTitleColor,商品说明文字颜色-productExplainColor,续定文字颜色-reNewColor,角标文字颜色-subscriptColor,角标左颜色-subscriptLeftColor,角标右颜色-subscriptRightColor,按钮颜色-buttonColor,按钮左颜色-buttonLeftColor,按钮右颜色-buttonRightColor,商品上颜色-productUpColor,商品下颜色-productDownColor",
  `member_commodity_param` COMMENT "会员参数配置,它是一个json串，对应的属性有:模块标题-modelTitleName,模块标题颜色-modelTitleColor,模块上颜色-modelUpColor,模块下颜色-modelDownColor",
  `create_time` COMMENT "创建时间",
  `create_by` COMMENT "新增者",
  `update_time` COMMENT "更新时间",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `page_title` COMMENT "页面标题"
) AS
SELECT `ods`.`ods_mg_marketing_campaign`.`id`, `ods`.`ods_mg_marketing_campaign`.`campaign_name`, `ods`.`ods_mg_marketing_campaign`.`language_code`, `ods`.`ods_mg_marketing_campaign`.`link_url`, `ods`.`ods_mg_marketing_campaign`.`link_id`, `ods`.`ods_mg_marketing_campaign`.`background_pic_url`, `ods`.`ods_mg_marketing_campaign`.`commodity_type`, `ods`.`ods_mg_marketing_campaign`.`sku_commodity_title`, `ods`.`ods_mg_marketing_campaign`.`sku_commodity_pic_url`, `ods`.`ods_mg_marketing_campaign`.`subscription_commodity_title`, `ods`.`ods_mg_marketing_campaign`.`subscription_commodity_pic_url`, `ods`.`ods_mg_marketing_campaign`.`explanation_up_color`, `ods`.`ods_mg_marketing_campaign`.`explanation_down_color`, `ods`.`ods_mg_marketing_campaign`.`help_link`, `ods`.`ods_mg_marketing_campaign`.`explanation`, `ods`.`ods_mg_marketing_campaign`.`sku_commodity_param`, `ods`.`ods_mg_marketing_campaign`.`subscription_commodity_param`, `ods`.`ods_mg_marketing_campaign`.`member_commodity_param`, hours_add(`ods`.`ods_mg_marketing_campaign`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_marketing_campaign`.`create_by`, hours_add(`ods`.`ods_mg_marketing_campaign`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_marketing_campaign`.`update_by`, `ods`.`ods_mg_marketing_campaign`.`del_flag`, `ods`.`ods_mg_marketing_campaign`.`page_title`
FROM `ods`.`ods_mg_marketing_campaign`;

-- ── dim.dim_mg_marketing_link_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_marketing_link_view`
(
  `id` COMMENT "id主键",
  `link_title` COMMENT "标题",
  `page_title` COMMENT "页面标题",
  `link_url` COMMENT "链接地址",
  `share_main_title` COMMENT "分享主标题",
  `share_sub_title` COMMENT "分享副标题",
  `language` COMMENT "语言",
  `icont_url` COMMENT "图标",
  `status` COMMENT "状态 0 = 停用，1 = 启用",
  `snow_id` COMMENT "雪花ID",
  `page_draft` COMMENT "页面信息草稿",
  `page_info` COMMENT "页面信息",
  `latest_save_time` COMMENT "最近一次保存时间",
  `latest_release_time` COMMENT "最近一次发布时间",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_marketing_link`.`id`, `ods`.`ods_mg_marketing_link`.`link_title`, `ods`.`ods_mg_marketing_link`.`page_title`, `ods`.`ods_mg_marketing_link`.`link_url`, `ods`.`ods_mg_marketing_link`.`share_main_title`, `ods`.`ods_mg_marketing_link`.`share_sub_title`, `ods`.`ods_mg_marketing_link`.`language`, `ods`.`ods_mg_marketing_link`.`icont_url`, `ods`.`ods_mg_marketing_link`.`status`, `ods`.`ods_mg_marketing_link`.`snow_id`, `ods`.`ods_mg_marketing_link`.`page_draft`, `ods`.`ods_mg_marketing_link`.`page_info`, hours_add(`ods`.`ods_mg_marketing_link`.`latest_save_time`, 8) AS `latest_save_time`, hours_add(`ods`.`ods_mg_marketing_link`.`latest_release_time`, 8) AS `latest_release_time`, `ods`.`ods_mg_marketing_link`.`create_by`, hours_add(`ods`.`ods_mg_marketing_link`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_marketing_link`.`update_by`, hours_add(`ods`.`ods_mg_marketing_link`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_marketing_link`.`remark`, `ods`.`ods_mg_marketing_link`.`del_flag`
FROM `ods`.`ods_mg_marketing_link`;

-- ── dim.dim_mg_material_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_material_view`
(
  `id` COMMENT "主键ID",
  `short_play_id` COMMENT "所属短剧ID",
  `title` COMMENT "素材标题",
  `cover_id` COMMENT "封面url",
  `upload_cover_id` COMMENT "上传图片url",
  `use_which_img` COMMENT "使用哪种图片 1剧封面 2上传图",
  `type` COMMENT "素材类型：10视频；20图片；",
  `video_url` COMMENT "视频url",
  `duration` COMMENT "视频时长",
  `video_status` COMMENT "视频状态",
  `resource_count` COMMENT "资源数量",
  `status` COMMENT "状态(0=>禁用,1=>启用)",
  `del_flag` COMMENT "是否删除(0:未删除,1:已删除)",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `tt_uuid` COMMENT "视频上传的uuid",
  `agent_id` COMMENT "代理商ID",
  `producer` COMMENT "制作者",
  `material_size` COMMENT "素材大小",
  `material_width` COMMENT "素材宽度",
  `material_height` COMMENT "素材高度",
  `language_code` COMMENT "语言",
  `language_name` COMMENT "描述",
  `file_md5` COMMENT "文件md5值",
  `frame_extraction_cover` COMMENT "抽帧封面图",
  `create_by_id` COMMENT "创建者id",
  `material_channel` COMMENT "渠道: 0-未知,1-tt,2-fb",
  `add_type` COMMENT "素材添加类型，0-未知,1-批量上传添加的素材,2-使用新增按钮新增素材",
  `optimizer` COMMENT "优化师缩写，默认值:own"
) AS
SELECT `ods`.`ods_mg_material`.`id`, `ods`.`ods_mg_material`.`short_play_id`, `ods`.`ods_mg_material`.`title`, `ods`.`ods_mg_material`.`cover_id`, `ods`.`ods_mg_material`.`upload_cover_id`, `ods`.`ods_mg_material`.`use_which_img`, `ods`.`ods_mg_material`.`type`, `ods`.`ods_mg_material`.`video_url`, `ods`.`ods_mg_material`.`duration`, `ods`.`ods_mg_material`.`video_status`, `ods`.`ods_mg_material`.`resource_count`, `ods`.`ods_mg_material`.`status`, `ods`.`ods_mg_material`.`del_flag`, `ods`.`ods_mg_material`.`create_by`, hours_add(`ods`.`ods_mg_material`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_material`.`update_by`, hours_add(`ods`.`ods_mg_material`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_material`.`remark`, `ods`.`ods_mg_material`.`tt_uuid`, `ods`.`ods_mg_material`.`agent_id`, `ods`.`ods_mg_material`.`producer`, `ods`.`ods_mg_material`.`material_size`, `ods`.`ods_mg_material`.`material_width`, `ods`.`ods_mg_material`.`material_height`, `ods`.`ods_mg_material`.`language_code`, `ods`.`ods_mg_material`.`language_name`, `ods`.`ods_mg_material`.`file_md5`, `ods`.`ods_mg_material`.`frame_extraction_cover`, `ods`.`ods_mg_material`.`create_by_id`, `ods`.`ods_mg_material`.`material_channel`, `ods`.`ods_mg_material`.`add_type`, `ods`.`ods_mg_material`.`optimizer`
FROM `ods`.`ods_mg_material`;

-- ── dim.dim_mg_optimizer_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_optimizer_view`
(
  `id` COMMENT "主键ID",
  `user_id` COMMENT "用户ID",
  `optimizer_short_name` COMMENT "优化师缩写",
  `optimizer_group_id` COMMENT "优化师分组ID",
  `notice_status` COMMENT "通知状态：1启用 0 禁用",
  `state` COMMENT "用户状态：（1正常 0停用 -1 删除），同步至用户表",
  `remark` COMMENT "备注",
  `syn_flag` COMMENT "同步标识：0非同步 1 初始化 2 增量",
  `role_type` COMMENT "角色类型：1优化师 2设计师",
  `des_group_id` COMMENT "设计师分组ID",
  `group_leader_type` COMMENT "组员类别：1 组长 0成员",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `del_flag` COMMENT "是否删除:1删除 0 未删除",
  `optimizer_group_name` COMMENT "优化师分组名称"
) AS
SELECT `ods`.`a`.`id`, `ods`.`a`.`user_id`, `ods`.`a`.`optimizer_short_name`, `ods`.`a`.`optimizer_group_id`, `ods`.`a`.`notice_status`, `ods`.`a`.`state`, `ods`.`a`.`remark`, `ods`.`a`.`syn_flag`, `ods`.`a`.`role_type`, `ods`.`a`.`des_group_id`, `ods`.`a`.`group_leader_type`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`del_flag`, `b`.`dict_label`
FROM `ods`.`ods_mg_optimizer` AS `a` LEFT OUTER JOIN (SELECT `ods`.`ods_sys_dict_data`.`dict_sort`, `ods`.`ods_sys_dict_data`.`dict_label`
FROM `ods`.`ods_sys_dict_data`
WHERE `ods`.`ods_sys_dict_data`.`dict_type` = 'optimizer_id_group_map') `b` ON `ods`.`a`.`optimizer_group_id` = `b`.`dict_sort`
WHERE (`ods`.`a`.`optimizer_short_name` != '') AND (`ods`.`a`.`optimizer_short_name` IS NOT NULL);

-- ── dim.dim_mg_points_ranking_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_points_ranking_view`
(
  `leaderboard_id` COMMENT "统一榜主键，与流水/快照 leaderboard_id 关联",
  `leaderboard_name` COMMENT "活动/榜名称(event_name)",
  `identifier` COMMENT "营销活动标识符",
  `location_x` COMMENT "展示位置x(仅营销活动榜)",
  `location_y` COMMENT "展示位置y(仅营销活动榜)",
  `points_start_time` COMMENT "积分统计开始时间(UTC+8)",
  `points_end_time` COMMENT "积分统计结束时间(UTC+8)",
  `default_show_rank_cnt` COMMENT "默认展示榜单人数",
  `max_show_rank_cnt` COMMENT "最大展示榜单人数",
  `prize_rankings` COMMENT "有奖名次(前X名有奖)",
  `business_type` COMMENT "业务类型 1营销活动 2全球榜",
  `business_type_name` COMMENT "业务类型中文名",
  `extended` COMMENT "扩展字段(JSON/文本，ODS原样)",
  `create_time` COMMENT "创建时间(UTC+8)",
  `update_time` COMMENT "更新时间(UTC+8)",
  `create_by` COMMENT "创建人",
  `update_by` COMMENT "修改人"
) AS
SELECT `ods`.`r`.`id` AS `leaderboard_id`, `ods`.`r`.`event_name` AS `leaderboard_name`, `ods`.`r`.`identifier`, `ods`.`r`.`location_x`, `ods`.`r`.`location_y`, hours_add(`ods`.`r`.`points_start_date`, 8) AS `points_start_time`, hours_add(`ods`.`r`.`points_end_date`, 8) AS `points_end_time`, `ods`.`r`.`default_show_rank_cnt`, `ods`.`r`.`max_show_rank_cnt`, `ods`.`r`.`prize_rankings`, `ods`.`r`.`business_type`, CASE `ods`.`r`.`business_type` WHEN 1 THEN '营销活动' WHEN 2 THEN '全球榜' ELSE '其他' END AS `business_type_name`, `ods`.`r`.`extended`, hours_add(`ods`.`r`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`r`.`update_time`, 8) AS `update_time`, `ods`.`r`.`create_by`, `ods`.`r`.`update_by`
FROM `ods`.`ods_mg_points_ranking` AS `r`
WHERE (ifnull(`ods`.`r`.`del_flag`, 0)) = 0;

-- ── dim.dim_mg_short_link_url_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_short_link_url_view`
(
  `id`,
  `link_remark`,
  `short_link_url`,
  `long_link_url`,
  `click_num`,
  `link_type`,
  `link_id`,
  `link_name`,
  `create_by`,
  `creator_id`,
  `create_time`,
  `update_by`,
  `update_time`,
  `del_flag`,
  `campaign_id`
) AS
SELECT `ods`.`ods_mg_short_link_url`.`id`, `ods`.`ods_mg_short_link_url`.`link_remark`, `ods`.`ods_mg_short_link_url`.`short_link_url`, `ods`.`ods_mg_short_link_url`.`long_link_url`, `ods`.`ods_mg_short_link_url`.`click_num`, `ods`.`ods_mg_short_link_url`.`link_type`, `ods`.`ods_mg_short_link_url`.`link_id`, `ods`.`ods_mg_short_link_url`.`link_name`, `ods`.`ods_mg_short_link_url`.`create_by`, `ods`.`ods_mg_short_link_url`.`creator_id`, hours_add(`ods`.`ods_mg_short_link_url`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_short_link_url`.`update_by`, hours_add(`ods`.`ods_mg_short_link_url`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_short_link_url`.`del_flag`, `ods`.`ods_mg_short_link_url`.`campaign_id`
FROM `ods`.`ods_mg_short_link_url`
WHERE `ods`.`ods_mg_short_link_url`.`del_flag` = 0;

-- ── dim.dim_mg_short_play_class_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_short_play_class_view`
(
  `id` COMMENT "主键id",
  `class_id` COMMENT "类目id",
  `short_play_id` COMMENT "短剧id",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `remark` COMMENT "备注",
  `sort` COMMENT "排序",
  `one_storey_class_id` COMMENT "一级类目ID"
) AS
SELECT `ods`.`ods_mg_short_play_class`.`id`, `ods`.`ods_mg_short_play_class`.`class_id`, `ods`.`ods_mg_short_play_class`.`short_play_id`, `ods`.`ods_mg_short_play_class`.`create_by`, hours_add(`ods`.`ods_mg_short_play_class`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_short_play_class`.`update_by`, hours_add(`ods`.`ods_mg_short_play_class`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_short_play_class`.`del_flag`, `ods`.`ods_mg_short_play_class`.`remark`, `ods`.`ods_mg_short_play_class`.`sort`, `ods`.`ods_mg_short_play_class`.`one_storey_class_id`
FROM `ods`.`ods_mg_short_play_class`;

-- ── dim.dim_mg_short_play_config_batch_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_short_play_config_batch_view`
(
  `id` COMMENT "主键id",
  `short_play_id` COMMENT "短剧id",
  `unlock_type` COMMENT "解锁类型（1 金币，2 广告，3 金币+广告）",
  `episode_price` COMMENT "单集价格（单位：金币 100=$1）",
  `lock_begin` COMMENT "收费卡点、从第X集开始收费",
  `ad_unlock_num` COMMENT "广告解锁次数",
  `auto_unlock_num` COMMENT "自动解锁集数（-1，表示余额能解锁的最大集数）",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_short_play_config_batch`.`id`, `ods`.`ods_mg_short_play_config_batch`.`short_play_id`, `ods`.`ods_mg_short_play_config_batch`.`unlock_type`, `ods`.`ods_mg_short_play_config_batch`.`episode_price`, `ods`.`ods_mg_short_play_config_batch`.`lock_begin`, `ods`.`ods_mg_short_play_config_batch`.`ad_unlock_num`, `ods`.`ods_mg_short_play_config_batch`.`auto_unlock_num`, `ods`.`ods_mg_short_play_config_batch`.`create_by`, hours_add(`ods`.`ods_mg_short_play_config_batch`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_short_play_config_batch`.`update_by`, hours_add(`ods`.`ods_mg_short_play_config_batch`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_short_play_config_batch`.`remark`, `ods`.`ods_mg_short_play_config_batch`.`del_flag`
FROM `ods`.`ods_mg_short_play_config_batch`
WHERE `ods`.`ods_mg_short_play_config_batch`.`del_flag` = 0;

-- ── dim.dim_mg_sku_product_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_sku_product_view`
(
  `id`,
  `product_name`,
  `recharge`,
  `recharge_value`,
  `coins`,
  `give_coins`,
  `give_count`,
  `is_disappear`,
  `gp_sku_id`,
  `ios_sku_id`,
  `product_status`,
  `create_by`,
  `create_time`,
  `update_by`,
  `update_time`,
  `deleted`,
  `provide_rate`,
  `given_coin_type`,
  `test_sku_id`
) AS
SELECT `ods`.`ods_mg_sku_product`.`id`, `ods`.`ods_mg_sku_product`.`product_name`, `ods`.`ods_mg_sku_product`.`recharge`, `ods`.`ods_mg_sku_product`.`recharge_value`, `ods`.`ods_mg_sku_product`.`coins`, `ods`.`ods_mg_sku_product`.`give_coins`, `ods`.`ods_mg_sku_product`.`give_count`, `ods`.`ods_mg_sku_product`.`is_disappear`, `ods`.`ods_mg_sku_product`.`gp_sku_id`, `ods`.`ods_mg_sku_product`.`ios_sku_id`, `ods`.`ods_mg_sku_product`.`product_status`, `ods`.`ods_mg_sku_product`.`create_by`, hours_add(`ods`.`ods_mg_sku_product`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_sku_product`.`update_by`, hours_add(`ods`.`ods_mg_sku_product`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_sku_product`.`deleted`, `ods`.`ods_mg_sku_product`.`provide_rate`, `ods`.`ods_mg_sku_product`.`given_coin_type`, `ods`.`ods_mg_sku_product`.`test_sku_id`
FROM `ods`.`ods_mg_sku_product`;

-- ── dim.dim_mg_team_contract_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_team_contract_view`
(
  `id`,
  `mode`,
  `team_id`,
  `rebate_type`,
  `rebate_value`,
  `start_time`,
  `end_time`,
  `android_channel_fee`,
  `ios_channel_fee`,
  `create_by`,
  `update_by`,
  `create_time`,
  `update_time`,
  `del_flag`
) AS
SELECT `ods`.`ods_mg_team_contract`.`id`, `ods`.`ods_mg_team_contract`.`mode`, `ods`.`ods_mg_team_contract`.`team_id`, `ods`.`ods_mg_team_contract`.`rebate_type`, `ods`.`ods_mg_team_contract`.`rebate_value`, hours_add(`ods`.`ods_mg_team_contract`.`start_time`, 8) AS `start_time`, hours_add(`ods`.`ods_mg_team_contract`.`end_time`, 8) AS `end_time`, `ods`.`ods_mg_team_contract`.`android_channel_fee`, `ods`.`ods_mg_team_contract`.`ios_channel_fee`, `ods`.`ods_mg_team_contract`.`create_by`, `ods`.`ods_mg_team_contract`.`update_by`, hours_add(`ods`.`ods_mg_team_contract`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_team_contract`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_team_contract`.`del_flag`
FROM `ods`.`ods_mg_team_contract`
WHERE `ods`.`ods_mg_team_contract`.`del_flag` = 0;

-- ── dim.dim_mg_video_ad_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_mg_video_ad_view`
(
  `id` COMMENT "主键ID",
  `material_id` COMMENT "依赖素材id",
  `material_title` COMMENT "素材标题",
  `campaign_id` COMMENT "系列id",
  `campaign_name` COMMENT "系列名称",
  `ad_group_id` COMMENT "广告组id",
  `ad_group_name` COMMENT "广告组名称",
  `ad_id` COMMENT "广告id",
  `ad_name` COMMENT "广告名称",
  `ad_operation_status` COMMENT "广告的操作状态(1.启用状态，2.未启用，3.冻结（无法再次启用）)",
  `ad_create_time` COMMENT "广告创建时间",
  `ad_disable_time` COMMENT "广告最后停用时间",
  `ad_user_id` COMMENT "广告账号id",
  `media_type` COMMENT "广告渠道 1 tiktok,2 facebook",
  `video_id` COMMENT "视频id",
  `video_create_time` COMMENT "视频创建时间",
  `media_material_id` COMMENT "第三方媒体id",
  `identity_id` COMMENT "身份id",
  `pixel_id` COMMENT "pixel_id",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间"
) AS
SELECT `ods`.`ods_mg_video_ad`.`id`, `ods`.`ods_mg_video_ad`.`material_id`, `ods`.`ods_mg_video_ad`.`material_title`, `ods`.`ods_mg_video_ad`.`campaign_id`, `ods`.`ods_mg_video_ad`.`campaign_name`, `ods`.`ods_mg_video_ad`.`ad_group_id`, `ods`.`ods_mg_video_ad`.`ad_group_name`, `ods`.`ods_mg_video_ad`.`ad_id`, `ods`.`ods_mg_video_ad`.`ad_name`, `ods`.`ods_mg_video_ad`.`ad_operation_status`, hours_add(`ods`.`ods_mg_video_ad`.`ad_create_time`, 8) AS `ad_create_time`, hours_add(`ods`.`ods_mg_video_ad`.`ad_disable_time`, 8) AS `ad_disable_time`, `ods`.`ods_mg_video_ad`.`ad_user_id`, `ods`.`ods_mg_video_ad`.`media_type`, `ods`.`ods_mg_video_ad`.`video_id`, hours_add(`ods`.`ods_mg_video_ad`.`video_create_time`, 8) AS `video_create_time`, `ods`.`ods_mg_video_ad`.`media_material_id`, `ods`.`ods_mg_video_ad`.`identity_id`, `ods`.`ods_mg_video_ad`.`pixel_id`, hours_add(`ods`.`ods_mg_video_ad`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_video_ad`.`update_time`, 8) AS `update_time`
FROM `ods`.`ods_mg_video_ad`;

-- ── dim.dim_resource_recommend_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_resource_recommend_view`
(
  `id` COMMENT "主键id",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `language_code` COMMENT "语言类型",
  `recommend_name` COMMENT "推荐名称",
  `resource_type` COMMENT "资源位 0-开屏页",
  `device_type` COMMENT "设备类型",
  `skip_type` COMMENT "跳转类型 0-短剧 1-h5 2-Native",
  `skip_value` COMMENT "跳转内容 可以为短剧id、h5链接、Native值",
  `is_long_term` COMMENT "是否长期有效 0-否 1-是",
  `start_datetime` COMMENT "推荐开始时间",
  `end_datetime` COMMENT "推荐结束时间",
  `resource_map` COMMENT "资源图",
  `button_colour` COMMENT "按钮颜色",
  `button_text` COMMENT "按钮文字",
  `weight` COMMENT "权重",
  `resource_status` COMMENT "状态 0-禁用 1-启用",
  `resource_map_shrink` COMMENT "资源图(收缩)地址最大长度不能超过512字符",
  `short_play_id` COMMENT "短剧id",
  `country_code` COMMENT "国家短码,多个用,号隔开",
  `campaign_url` COMMENT "常规营销活动url",
  `extend_field` COMMENT "扩展字段，它是一个json对象:adsType-资源类型（1-图片，2-视频），adsTitle-广告标题，adsVideoId-视频id，adsText-广告描述，adsContent-引导文案,picFlag-图标,campaignId-活动ID,campaignName-活动名称",
  `create_by` COMMENT "创建者",
  `create_user_id` COMMENT "创建者ID",
  `audiences_ids`
) AS
SELECT `ods`.`ods_mg_resource_recommend`.`id`, hours_add(`ods`.`ods_mg_resource_recommend`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_resource_recommend`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_resource_recommend`.`update_by`, `ods`.`ods_mg_resource_recommend`.`del_flag`, `ods`.`ods_mg_resource_recommend`.`language_code`, `ods`.`ods_mg_resource_recommend`.`recommend_name`, `ods`.`ods_mg_resource_recommend`.`resource_type`, `ods`.`ods_mg_resource_recommend`.`device_type`, `ods`.`ods_mg_resource_recommend`.`skip_type`, `ods`.`ods_mg_resource_recommend`.`skip_value`, `ods`.`ods_mg_resource_recommend`.`is_long_term`, hours_add(`ods`.`ods_mg_resource_recommend`.`start_datetime`, 8) AS `start_datetime`, hours_add(`ods`.`ods_mg_resource_recommend`.`end_datetime`, 8) AS `end_datetime`, `ods`.`ods_mg_resource_recommend`.`resource_map`, `ods`.`ods_mg_resource_recommend`.`button_colour`, `ods`.`ods_mg_resource_recommend`.`button_text`, `ods`.`ods_mg_resource_recommend`.`weight`, `ods`.`ods_mg_resource_recommend`.`resource_status`, `ods`.`ods_mg_resource_recommend`.`resource_map_shrink`, `ods`.`ods_mg_resource_recommend`.`short_play_id`, `ods`.`ods_mg_resource_recommend`.`country_code`, `ods`.`ods_mg_resource_recommend`.`campaign_url`, `ods`.`ods_mg_resource_recommend`.`extend_field`, `ods`.`ods_mg_resource_recommend`.`create_by`, `ods`.`ods_mg_resource_recommend`.`create_user_id`, `ods`.`ods_mg_resource_recommend`.`audiences_ids`
FROM `ods`.`ods_mg_resource_recommend`;

-- ── dim.dim_short_play_config_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_short_play_config_view`
(
  `id` COMMENT "主键id",
  `short_play_id` COMMENT "短剧id",
  `level` COMMENT "级别",
  `country_code` COMMENT "国家短码",
  `unlock_type` COMMENT "解锁类型（1 金币，2 广告，3 金币+广告）",
  `unlock_style` COMMENT "解锁展示样式（1 半屏，2 弹框）",
  `unlock_type_ab` COMMENT "解锁类型为广告+金币时 解锁流程（1 同时展示，2 先金币后广告，3 先广告后金币 ）",
  `lock_begin` COMMENT "收费卡点、从第X集开始收费",
  `episode_price` COMMENT "单集价格（单位：金币 100=$1）",
  `revision` COMMENT "乐观锁",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `platform` COMMENT "安卓: 1苹果 : 2",
  `ad_unlock_num` COMMENT "广告解锁次数",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_short_play_config`.`id`, `ods`.`ods_mg_short_play_config`.`short_play_id`, `ods`.`ods_mg_short_play_config`.`level`, `ods`.`ods_mg_short_play_config`.`country_code`, `ods`.`ods_mg_short_play_config`.`unlock_type`, `ods`.`ods_mg_short_play_config`.`unlock_style`, `ods`.`ods_mg_short_play_config`.`unlock_type_ab`, `ods`.`ods_mg_short_play_config`.`lock_begin`, `ods`.`ods_mg_short_play_config`.`episode_price`, `ods`.`ods_mg_short_play_config`.`revision`, `ods`.`ods_mg_short_play_config`.`create_by`, hours_add(`ods`.`ods_mg_short_play_config`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_short_play_config`.`update_by`, hours_add(`ods`.`ods_mg_short_play_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_short_play_config`.`remark`, `ods`.`ods_mg_short_play_config`.`platform`, `ods`.`ods_mg_short_play_config`.`ad_unlock_num`, `ods`.`ods_mg_short_play_config`.`del_flag`
FROM `ods`.`ods_mg_short_play_config`;

-- ── dim.dim_short_play_drama_info_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_short_play_drama_info_view`
(
  `drama_id` COMMENT "集id（主键id）",
  `short_play_id` COMMENT "短剧id",
  `short_play_code` COMMENT "短剧code(对应reel_id)",
  `video_duration` COMMENT "视频时长单位s",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `recommend_content` COMMENT "推荐语",
  `summary` COMMENT "简介",
  `release_time` COMMENT "上架时间",
  `release_status` COMMENT "上架状态'0 未上架 1已上架 2已下架',",
  `episode` COMMENT "第几集",
  `video_type` COMMENT "1剧集 2剧集所属花絮3高能"
) AS
SELECT `ods`.`a`.`id` AS `drama_id`, `ods`.`a`.`short_play_id`, `ods`.`b`.`short_play_code`, `ods`.`a`.`video_duration`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `hours_add(a.create_time, 8)`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `hours_add(a.update_time, 8)`, `ods`.`a`.`remark`, `ods`.`a`.`recommend_content`, `ods`.`a`.`summary`, hours_add(`ods`.`a`.`release_time`, 8) AS `hours_add(a.release_time, 8)`, `ods`.`a`.`release_status`, `ods`.`a`.`episode_num` AS `episode`, `ods`.`a`.`video_type`
FROM `ods`.`ods_mg_drama` AS `a` INNER JOIN `ods`.`ods_mg_short_play` AS `b` ON `ods`.`a`.`short_play_id` = `ods`.`b`.`id`;

-- ── dim.dim_short_play_info_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_short_play_info_view`
(
  `short_play_id`,
  `short_play_code`,
  `total_episodes`,
  `origin_release_time`,
  `short_play_name`,
  `short_play_name_alias`,
  `short_play_type`,
  `short_play_business`,
  `short_play_screenwriter`,
  `short_play_chief_editor_of`,
  `short_play_chief_editor_of_z`,
  `short_play_content_team`,
  `language_code`,
  `language_name`,
  `label_name`
) AS
SELECT `ods`.`a`.`id` AS `short_play_id`, `ods`.`a`.`short_play_code`, `ods`.`a`.`total_episodes`, `ods`.`a`.`origin_release_time`, `ods`.`a`.`short_play_name`, `ods`.`a`.`short_play_name_alias`, `ods`.`a`.`short_play_type`, `ods`.`a`.`short_play_business`, `ods`.`a`.`short_play_screenwriter`, `ods`.`a`.`short_play_chief_editor_of`, `ods`.`a`.`short_play_chief_editor_of_z`, `ods`.`a`.`short_play_content_team`, array_join(`b`.`language_code`, ',') AS `language_code`, array_join(`b`.`language_name`, ',') AS `language_name`, `c`.`label_name`
FROM `ods`.`ods_mg_short_play` AS `a` LEFT OUTER JOIN (SELECT `ods`.`ods_mg_short_play_language`.`short_play_code`, array_agg(DISTINCT `ods`.`ods_mg_short_play_language`.`language_code` ORDER BY `ods`.`ods_mg_short_play_language`.`language_code` ASC) AS `language_code`, array_agg(DISTINCT `ods`.`ods_mg_short_play_language`.`language_name` ORDER BY `ods`.`ods_mg_short_play_language`.`language_name` ASC) AS `language_name`
FROM `ods`.`ods_mg_short_play_language`
GROUP BY 1) `b` ON `ods`.`a`.`short_play_code` = `b`.`short_play_code` LEFT OUTER JOIN (SELECT `ods`.`t1`.`short_play_id`, array_join(array_agg(DISTINCT `ods`.`t2`.`label_name` ORDER BY `ods`.`t2`.`label_name` ASC), ',') AS `label_name`
FROM `ods`.`ods_mg_short_play_label` AS `t1` LEFT OUTER JOIN `ods`.`ods_mg_label` AS `t2` ON `ods`.`t1`.`label_id` = `ods`.`t2`.`id`
GROUP BY 1) `c` ON `ods`.`a`.`id` = `c`.`short_play_id`;

-- ── dim.dim_short_play_trailer_info_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_short_play_trailer_info_view`
(
  `trailer_id` COMMENT "预告片剧id,(埋点事件预告片上报时候的reel_id,与正片上报的reel_id不一样）",
  `short_play_id` COMMENT "短剧id",
  `cover_id` COMMENT "封面图",
  `play_num` COMMENT "播放量",
  `un_lock_num` COMMENT "解锁人数",
  `video_duration` COMMENT "视频时长单位s",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `recommend_content` COMMENT "推荐语",
  `summary` COMMENT "简介",
  `release_time` COMMENT "上架时间",
  `release_status` COMMENT "上架状态'0 未上架 1已上架 2已下架',",
  `video_type` COMMENT "1剧集 2剧集所属花絮3高能4.预告",
  `video_url_old` COMMENT "视频地址",
  `tt_uuid` COMMENT "视频映射uuid",
  `tt_file_key` COMMENT "视频上传的文件key(ttUplader.add后生成的)",
  `tt_video_status` COMMENT "视频的文件状态",
  `tt_file_suffix` COMMENT "视频的文件后缀(带.的)",
  `video_url` COMMENT "视频地址",
  `tt_source_file_name` COMMENT "视频的源文件名",
  `tt_video_status_480` COMMENT "视频的480状态",
  `tt_video_status_720` COMMENT "视频的720状态",
  `tt_video_status_1080` COMMENT "视频的1080状态",
  `frame_extraction_cover` COMMENT "抽帧封面图",
  `bitrate` COMMENT "码率，单位为 bps",
  `codec` COMMENT "编码类型(例：H265)",
  `show_scene` COMMENT "展示场景(1.Feed流、2.合并剧)：多个使用','号分割",
  `aspect_ratio` COMMENT "视频的宽高比",
  `encrypted_video_url` COMMENT "视频地址(加密)"
) AS
SELECT `ods`.`ods_mg_drama_trailer`.`id` AS `short_play_code`, `ods`.`ods_mg_drama_trailer`.`short_play_id`, `ods`.`ods_mg_drama_trailer`.`cover_id`, `ods`.`ods_mg_drama_trailer`.`play_num`, `ods`.`ods_mg_drama_trailer`.`un_lock_num`, `ods`.`ods_mg_drama_trailer`.`video_duration`, `ods`.`ods_mg_drama_trailer`.`create_by`, hours_add(`ods`.`ods_mg_drama_trailer`.`create_time`, 8) AS `hours_add(create_time, 8)`, `ods`.`ods_mg_drama_trailer`.`update_by`, hours_add(`ods`.`ods_mg_drama_trailer`.`update_time`, 8) AS `hours_add(update_time, 8)`, `ods`.`ods_mg_drama_trailer`.`remark`, `ods`.`ods_mg_drama_trailer`.`recommend_content`, `ods`.`ods_mg_drama_trailer`.`summary`, hours_add(`ods`.`ods_mg_drama_trailer`.`release_time`, 8) AS `release_time`, `ods`.`ods_mg_drama_trailer`.`release_status`, `ods`.`ods_mg_drama_trailer`.`video_type`, `ods`.`ods_mg_drama_trailer`.`video_url_old`, `ods`.`ods_mg_drama_trailer`.`tt_uuid`, `ods`.`ods_mg_drama_trailer`.`tt_file_key`, `ods`.`ods_mg_drama_trailer`.`tt_video_status`, `ods`.`ods_mg_drama_trailer`.`tt_file_suffix`, `ods`.`ods_mg_drama_trailer`.`video_url`, `ods`.`ods_mg_drama_trailer`.`tt_source_file_name`, `ods`.`ods_mg_drama_trailer`.`tt_video_status_480`, `ods`.`ods_mg_drama_trailer`.`tt_video_status_720`, `ods`.`ods_mg_drama_trailer`.`tt_video_status_1080`, `ods`.`ods_mg_drama_trailer`.`frame_extraction_cover`, `ods`.`ods_mg_drama_trailer`.`bitrate`, `ods`.`ods_mg_drama_trailer`.`codec`, `ods`.`ods_mg_drama_trailer`.`show_scene`, `ods`.`ods_mg_drama_trailer`.`aspect_ratio`, `ods`.`ods_mg_drama_trailer`.`encrypted_video_url`
FROM `ods`.`ods_mg_drama_trailer`;

-- ── dim.dim_sku_model_config_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_sku_model_config_view`
(
  `id`,
  `fid` COMMENT "hi_sku_model 的ID",
  `sku_type` COMMENT "sku类型0.主推SKU 1:B1 2:B2 3:B3 4:B4 5:B5 6 :B6 7:挽留sku",
  `sku_id` COMMENT "sku_product_Id",
  `subscript_en` COMMENT "角标文案-英语",
  `subscript_zh` COMMENT "角标文案-中文",
  `s_sku_id` COMMENT "（补充）sku_product_Id",
  `s_subscript_en` COMMENT "（补充）角标文案-英语",
  `s_subscript_zh` COMMENT "（补充）角标文案-中文",
  `give_coins` COMMENT "挽留赠送金币数 （sku_type=7时）",
  `retention_time` COMMENT "挽留时长 （sku_type=7时）单位分钟",
  `buy_max_num` COMMENT "最大可购买次数（sku_type=7时）",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `provide_rate` COMMENT "赠送比例",
  `given_coin_type` COMMENT "赠送coin类型 1coin 2bonus",
  `device_type` COMMENT "设备类型 1-安卓 2-ios",
  `subscript_json` COMMENT "角标文案-json数组",
  `s_subscript_json` COMMENT "（补充）角标文案-json数组",
  `language_code` COMMENT "语言",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_sku_model_config`.`id`, `ods`.`ods_mg_sku_model_config`.`fid`, `ods`.`ods_mg_sku_model_config`.`sku_type`, `ods`.`ods_mg_sku_model_config`.`sku_id`, `ods`.`ods_mg_sku_model_config`.`subscript_en`, `ods`.`ods_mg_sku_model_config`.`subscript_zh`, `ods`.`ods_mg_sku_model_config`.`s_sku_id`, `ods`.`ods_mg_sku_model_config`.`s_subscript_en`, `ods`.`ods_mg_sku_model_config`.`s_subscript_zh`, `ods`.`ods_mg_sku_model_config`.`give_coins`, `ods`.`ods_mg_sku_model_config`.`retention_time`, `ods`.`ods_mg_sku_model_config`.`buy_max_num`, `ods`.`ods_mg_sku_model_config`.`create_by`, hours_add(`ods`.`ods_mg_sku_model_config`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_sku_model_config`.`update_by`, hours_add(`ods`.`ods_mg_sku_model_config`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_sku_model_config`.`provide_rate`, `ods`.`ods_mg_sku_model_config`.`given_coin_type`, `ods`.`ods_mg_sku_model_config`.`device_type`, `ods`.`ods_mg_sku_model_config`.`subscript_json`, `ods`.`ods_mg_sku_model_config`.`s_subscript_json`, `ods`.`ods_mg_sku_model_config`.`language_code`, `ods`.`ods_mg_sku_model_config`.`del_flag`
FROM `ods`.`ods_mg_sku_model_config`;

-- ── dim.dim_sub_product_info_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_sub_product_info_view`
(
  `product_id` COMMENT "主键ID",
  `country_code` COMMENT "国家短码",
  `subscription_id` COMMENT "订阅ID",
  `name` COMMENT "订阅商品名称",
  `platform` COMMENT "安卓: 1.Android 苹果 :2.iOS",
  `sku_id` COMMENT "SKU ID",
  `test_sku_id` COMMENT "test SKU ID",
  `pay_amount` COMMENT "支付金额",
  `source_coins` COMMENT "原金币数",
  `source_bonus` COMMENT "原bonus数",
  `coins` COMMENT "coins数量",
  `bonus` COMMENT "bonus数量",
  `duration` COMMENT "订阅时长(天)",
  `type` COMMENT "订阅类型：1.周卡，2.月卡，3.季卡，4.年卡",
  `rights` COMMENT "订阅权益：多个使用','号分割",
  `rights_desc` COMMENT "权益描述",
  `first_amount` COMMENT "首充金额",
  `create_by` COMMENT "创建人",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "修改人",
  `update_time` COMMENT "修改时间",
  `del_flag` COMMENT "是否已删除：0未删除，1已删除",
  `group_code` COMMENT "聚合ID",
  `group_sort` COMMENT "聚合排序,asc",
  `show_scene` COMMENT "展示场景(1.订阅聚合页、2.解锁弹框、3.充值页)：多个使用','号分割",
  `card_style` COMMENT "卡片样式",
  `sku_type` COMMENT "SKU类型",
  `subscription_template_id` COMMENT "订阅模版主表ID",
  `is_main` COMMENT "是否主推，1是，0否",
  `sort` COMMENT "排序"
) AS
SELECT `ods`.`a`.`id` AS `product_id`, `ods`.`a`.`country_code`, `ods`.`a`.`subscription_id`, `ods`.`b`.`name`, `ods`.`a`.`platform`, `ods`.`a`.`sku_id`, `ods`.`a`.`test_sku_id`, `ods`.`a`.`pay_amount`, `ods`.`a`.`source_coins`, `ods`.`a`.`source_bonus`, `ods`.`a`.`coins`, `ods`.`a`.`bonus`, `ods`.`a`.`duration`, `ods`.`a`.`type`, `ods`.`a`.`rights`, `ods`.`a`.`rights_desc`, `ods`.`a`.`first_amount`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`del_flag`, `ods`.`a`.`group_code`, `ods`.`a`.`group_sort`, `ods`.`a`.`show_scene`, `ods`.`a`.`card_style`, `ods`.`a`.`sku_type`, `ods`.`a`.`subscription_template_id`, `ods`.`a`.`is_main`, `ods`.`a`.`sort`
FROM `ods`.`ods_mg_subscription_product` AS `a` LEFT OUTER JOIN `ods`.`ods_mg_subscription_config` AS `b` ON `ods`.`a`.`subscription_id` = `ods`.`b`.`id`;

-- ── dim.dim_sys_dict_data_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_sys_dict_data_view`
(
  `dict_code` COMMENT "字典编码",
  `dict_sort` COMMENT "字典排序",
  `dict_label` COMMENT "字典标签",
  `dict_value` COMMENT "字典键值",
  `dict_type` COMMENT "字典类型",
  `css_class` COMMENT "样式属性（其他样式扩展）",
  `list_class` COMMENT "表格回显样式",
  `is_default` COMMENT "是否默认（Y是 N否）",
  `status` COMMENT "状态（0正常 1停用）",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注"
) AS
SELECT `ods`.`ods_sys_dict_data`.`dict_code`, `ods`.`ods_sys_dict_data`.`dict_sort`, `ods`.`ods_sys_dict_data`.`dict_label`, `ods`.`ods_sys_dict_data`.`dict_value`, `ods`.`ods_sys_dict_data`.`dict_type`, `ods`.`ods_sys_dict_data`.`css_class`, `ods`.`ods_sys_dict_data`.`list_class`, `ods`.`ods_sys_dict_data`.`is_default`, `ods`.`ods_sys_dict_data`.`status`, `ods`.`ods_sys_dict_data`.`create_by`, hours_add(`ods`.`ods_sys_dict_data`.`create_time`, 8) AS `create_time`, `ods`.`ods_sys_dict_data`.`update_by`, hours_add(`ods`.`ods_sys_dict_data`.`update_time`, 8) AS `update_time`, `ods`.`ods_sys_dict_data`.`remark`
FROM `ods`.`ods_sys_dict_data`;

-- ── dim.dim_user_account_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_user_account_view`
(
  `dt` COMMENT "注册日期",
  `user_id` COMMENT "用户id",
  `user_name` COMMENT "用户名称",
  `nick_name` COMMENT "用户昵称",
  `first_name` COMMENT "名",
  `last_name` COMMENT "姓",
  `phone` COMMENT "手机号",
  `account` COMMENT "三方账号",
  `role` COMMENT "角色;1.游客2正式用户",
  `coins` COMMENT "金币;金币",
  `bonus` COMMENT "余额;余额",
  `head_picture_url` COMMENT "头像;头像",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间 utc8",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间 utc8",
  `remark` COMMENT "备注",
  `tripartite_code` COMMENT "第三方 GOOGLE(10, " 谷歌原生登陆") FACEBOOK(20, " 脸书登陆") APPLE(80, " 苹果原生登陆") FIREBASE(1000, " FIREBASE登陆")",
  `firebase_source` COMMENT "firebase 中的第三方类型 GOOGLE(10, " 谷歌原生登陆") FACEBOOK(20, " 脸书登陆") APPLE(80, " 苹果原生登陆")",
  `bind_time` COMMENT "第三方类型绑定时间 utc8",
  `country_name` COMMENT "国家名称",
  `region` COMMENT "州、省",
  `region_name` COMMENT "州、省名称",
  `city` COMMENT "城市名称",
  `postal_code` COMMENT "邮编",
  `lat_lon` COMMENT "经纬度",
  `device_code` COMMENT "设备编号",
  `user_status` COMMENT "0正常 1停用 2删除",
  `sex` COMMENT "0 男 1女 2未知",
  `email` COMMENT "邮箱",
  `device_id` COMMENT "设备id",
  `ip_address` COMMENT "ip地址",
  `country_code` COMMENT "国家编码",
  `latest_active_date` COMMENT "用户最近的活跃时间 utc8",
  `platform` COMMENT "平台 1-安卓  2-ios",
  `is_recharge` COMMENT "是否是充值",
  `latest_active_ip` COMMENT "最后更新ip地址",
  `short_play_id` COMMENT "第一部金币解锁的剧",
  `language_code`,
  `device_model` COMMENT "设备型号"
) AS
SELECT date(hours_add(`ods`.`ods_bs_user`.`create_time`, 8)) AS `dt`, `ods`.`ods_bs_user`.`user_id`, `ods`.`ods_bs_user`.`user_name`, `ods`.`ods_bs_user`.`nick_name`, `ods`.`ods_bs_user`.`first_name`, `ods`.`ods_bs_user`.`last_name`, `ods`.`ods_bs_user`.`phone`, `ods`.`ods_bs_user`.`account`, `ods`.`ods_bs_user`.`role`, `ods`.`ods_bs_user`.`coins`, `ods`.`ods_bs_user`.`bonus`, `ods`.`ods_bs_user`.`head_picture_url`, `ods`.`ods_bs_user`.`create_by`, hours_add(`ods`.`ods_bs_user`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_user`.`update_by`, hours_add(`ods`.`ods_bs_user`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_user`.`remark`, `ods`.`ods_bs_user`.`tripartite_code`, `ods`.`ods_bs_user`.`firebase_source`, hours_add(`ods`.`ods_bs_user`.`bind_time`, 8) AS `bind_time`, `ods`.`ods_bs_user`.`country_name`, `ods`.`ods_bs_user`.`region`, `ods`.`ods_bs_user`.`region_name`, `ods`.`ods_bs_user`.`city`, `ods`.`ods_bs_user`.`postal_code`, `ods`.`ods_bs_user`.`lat_lon`, `ods`.`ods_bs_user`.`device_code`, `ods`.`ods_bs_user`.`user_status`, `ods`.`ods_bs_user`.`sex`, `ods`.`ods_bs_user`.`email`, `ods`.`ods_bs_user`.`device_id`, `ods`.`ods_bs_user`.`ip_address`, `ods`.`ods_bs_user`.`country_code`, hours_add(`ods`.`ods_bs_user`.`latest_active_date`, 8) AS `hours_add(latest_active_date, 8)`, `ods`.`ods_bs_user`.`platform`, `ods`.`ods_bs_user`.`is_recharge`, `ods`.`ods_bs_user`.`latest_active_ip`, `ods`.`ods_bs_user`.`short_play_id`, `ods`.`ods_bs_user`.`language_code`, `ods`.`ods_bs_user`.`device_model`
FROM `ods`.`ods_bs_user`
WHERE ((`ods`.`ods_bs_user`.`tripartite_code` IN ('201', '202', '203')) OR (`ods`.`ods_bs_user`.`ip_address` != '47.252.20.69')) AND ((`ods`.`ods_bs_user`.`tripartite_code` IN ('201', '202', '203')) OR (`ods`.`ods_bs_user`.`latest_active_ip` != '47.252.20.69'));

-- ── dim.dim_user_account_view_bak ──────────────────────────────────────
CREATE VIEW `dim`.`dim_user_account_view_bak`
(
  `dt` COMMENT "注册日期",
  `user_id` COMMENT "用户id",
  `user_name` COMMENT "用户名称",
  `nick_name` COMMENT "用户昵称",
  `first_name` COMMENT "名",
  `last_name` COMMENT "姓",
  `phone` COMMENT "手机号",
  `account` COMMENT "三方账号",
  `role` COMMENT "角色;1.游客2正式用户",
  `coins` COMMENT "金币;金币",
  `bonus` COMMENT "余额;余额",
  `head_picture_url` COMMENT "头像;头像",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间 utc8",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间 utc8",
  `remark` COMMENT "备注",
  `tripartite_code` COMMENT "第三方 GOOGLE(10, " 谷歌原生登陆") FACEBOOK(20, " 脸书登陆") APPLE(80, " 苹果原生登陆") FIREBASE(1000, " FIREBASE登陆")",
  `firebase_source` COMMENT "firebase 中的第三方类型 GOOGLE(10, " 谷歌原生登陆") FACEBOOK(20, " 脸书登陆") APPLE(80, " 苹果原生登陆")",
  `bind_time` COMMENT "第三方类型绑定时间 utc8",
  `country_name` COMMENT "国家名称",
  `region` COMMENT "州、省",
  `region_name` COMMENT "州、省名称",
  `city` COMMENT "城市名称",
  `postal_code` COMMENT "邮编",
  `lat_lon` COMMENT "经纬度",
  `device_code` COMMENT "设备编号",
  `user_status` COMMENT "0正常 1停用 2删除",
  `sex` COMMENT "0 男 1女 2未知",
  `email` COMMENT "邮箱",
  `device_id` COMMENT "设备id",
  `ip_address` COMMENT "ip地址",
  `country_code` COMMENT "国家编码",
  `latest_active_date` COMMENT "用户最近的活跃时间 utc8",
  `platform` COMMENT "平台 1-安卓  2-ios",
  `is_recharge` COMMENT "是否是充值",
  `latest_active_ip` COMMENT "最后更新ip地址",
  `short_play_id` COMMENT "第一部金币解锁的剧",
  `language_code`,
  `device_model` COMMENT "设备型号"
) AS
SELECT date(hours_add(`ods`.`ods_bs_user`.`create_time`, 8)) AS `dt`, `ods`.`ods_bs_user`.`user_id`, `ods`.`ods_bs_user`.`user_name`, `ods`.`ods_bs_user`.`nick_name`, `ods`.`ods_bs_user`.`first_name`, `ods`.`ods_bs_user`.`last_name`, `ods`.`ods_bs_user`.`phone`, `ods`.`ods_bs_user`.`account`, `ods`.`ods_bs_user`.`role`, `ods`.`ods_bs_user`.`coins`, `ods`.`ods_bs_user`.`bonus`, `ods`.`ods_bs_user`.`head_picture_url`, `ods`.`ods_bs_user`.`create_by`, hours_add(`ods`.`ods_bs_user`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_user`.`update_by`, hours_add(`ods`.`ods_bs_user`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_user`.`remark`, `ods`.`ods_bs_user`.`tripartite_code`, `ods`.`ods_bs_user`.`firebase_source`, hours_add(`ods`.`ods_bs_user`.`bind_time`, 8) AS `bind_time`, `ods`.`ods_bs_user`.`country_name`, `ods`.`ods_bs_user`.`region`, `ods`.`ods_bs_user`.`region_name`, `ods`.`ods_bs_user`.`city`, `ods`.`ods_bs_user`.`postal_code`, `ods`.`ods_bs_user`.`lat_lon`, `ods`.`ods_bs_user`.`device_code`, `ods`.`ods_bs_user`.`user_status`, `ods`.`ods_bs_user`.`sex`, `ods`.`ods_bs_user`.`email`, `ods`.`ods_bs_user`.`device_id`, `ods`.`ods_bs_user`.`ip_address`, `ods`.`ods_bs_user`.`country_code`, hours_add(`ods`.`ods_bs_user`.`latest_active_date`, 8) AS `hours_add(latest_active_date, 8)`, `ods`.`ods_bs_user`.`platform`, `ods`.`ods_bs_user`.`is_recharge`, `ods`.`ods_bs_user`.`latest_active_ip`, `ods`.`ods_bs_user`.`short_play_id`, `ods`.`ods_bs_user`.`language_code`, `ods`.`ods_bs_user`.`device_model`
FROM `ods`.`ods_bs_user`
WHERE (`ods`.`ods_bs_user`.`ip_address` != '47.252.20.69') AND (`ods`.`ods_bs_user`.`latest_active_ip` != '47.252.20.69');

-- ── dim.dim_white_device_view ──────────────────────────────────────
CREATE VIEW `dim`.`dim_white_device_view`
(
  `id` COMMENT "自增id",
  `user_id` COMMENT "用户id",
  `device_code` COMMENT "设备code"
) AS
SELECT `ods`.`ods_bs_white_device`.`id`, `ods`.`ods_bs_white_device`.`user_id`, `ods`.`ods_bs_white_device`.`device_code`
FROM `ods`.`ods_bs_white_device`;

-- ── dwd.dwd_ad_bs_ad_match_tmp_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_ad_bs_ad_match_tmp_view`
(
  `dt` COMMENT "create_time日期",
  `id` COMMENT "自增id",
  `app_report_id`,
  `platform` COMMENT "1 安卓2ios",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间utc8",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间utc8",
  `device_id` COMMENT "安卓:deviceId iOS:idfa",
  `campaign_name` COMMENT "广告系列名称",
  `campaign_id` COMMENT "广告系列id",
  `adset_id` COMMENT "广告主id",
  `ff_adid` COMMENT "落地页id",
  `idfa` COMMENT "Idea",
  `short_play_code` COMMENT "短剧code",
  `gaid` COMMENT "安卓gaid",
  `namespace` COMMENT "app包名",
  `locale` COMMENT "操作系统语言",
  `app_version` COMMENT "app版本号",
  `name` COMMENT "应用名",
  `is_match` COMMENT "是否已匹配归因1 是2否",
  `first_install` COMMENT "1是2否",
  `trace_id` COMMENT "请求id",
  `system_version` COMMENT "系统版本号",
  `device_info` COMMENT "deviceInfo",
  `report_type` COMMENT "1表示回传全部 2表示回传首次",
  `external_id` COMMENT "external_id",
  `user_id` COMMENT "用户id",
  `is_stat_report` COMMENT "统计报表使用 0 不使用 1 使用",
  `is_valid_report_v3` COMMENT "v3版本报表中是否有效 1 有效",
  `utm_source` COMMENT "广告渠道标识",
  `is_net_alliance` COMMENT "是否网盟用户： 1 是",
  `cp_channel` COMMENT "渠道",
  `cp_invest` COMMENT "投放方式",
  `cp_campaign_name` COMMENT "投放名称",
  `cp_account_id` COMMENT "广告账号ID",
  `cp_optimizer` COMMENT "优化师",
  `cp_optimizer_group_id` COMMENT "优化师分组ID",
  `cp_group_leader_type` COMMENT "组员类别：1 组长 0成员",
  `cp_role_type` COMMENT "角色类型：1优化师 2设计师",
  `cp_short_play_id` COMMENT "短剧id",
  `cp_short_play_code` COMMENT "短剧编号"
) AS
SELECT date(hours_add(`ods`.`a`.`create_time`, 8)) AS `dt`, `ods`.`a`.`id`, `ods`.`a`.`app_report_id`, lower(`ods`.`a`.`platform`) AS `platform`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`device_id`, `ods`.`a`.`campaign_name`, `ods`.`a`.`campaign_id`, `ods`.`a`.`adset_id`, `ods`.`a`.`ff_adid`, `ods`.`a`.`idfa`, `ods`.`a`.`short_play_id` AS `short_play_code`, `ods`.`a`.`gaid`, `ods`.`a`.`namespace`, `ods`.`a`.`locale`, `ods`.`a`.`app_version`, `ods`.`a`.`name`, `ods`.`a`.`is_match`, `ods`.`a`.`first_install`, `ods`.`a`.`trace_id`, `ods`.`a`.`system_version`, `ods`.`a`.`device_info`, `ods`.`a`.`report_type`, `ods`.`a`.`external_id`, `ods`.`a`.`user_id`, `ods`.`a`.`is_stat_report`, `ods`.`a`.`is_valid_report_v3`, `ods`.`a`.`utm_source`, `ods`.`a`.`is_net_alliance`, `ods`.`b`.`channel` AS `cp_channel`, `ods`.`b`.`invest` AS `cp_invest`, `ods`.`b`.`campaign_name` AS `cp_campaign_name`, `ods`.`b`.`account_id` AS `cp_account_id`, `ods`.`b`.`optimizer` AS `cp_optimizer`, `ods`.`c`.`optimizer_group_id`, `ods`.`c`.`group_leader_type`, `ods`.`c`.`role_type`, `ods`.`b`.`short_play_id` AS `cp_short_play_id`, `ods`.`b`.`short_play_code` AS `cp_short_play_code`
FROM `ods`.`ods_bs_ad_match_tmp` AS `a` LEFT OUTER JOIN `ods`.`ods_mg_campaign` AS `b` ON `ods`.`a`.`campaign_id` = `ods`.`b`.`campaign_id` LEFT OUTER JOIN `ods`.`ods_mg_optimizer` AS `c` ON `ods`.`b`.`optimizer` = `ods`.`c`.`optimizer_short_name`
WHERE NOT (`ods`.`a`.`campaign_id` REGEXP '[^0-9]');

-- ── dwd.dwd_ad_bs_ad_match_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_ad_bs_ad_match_view`
(
  `dt` COMMENT "create_time日期",
  `id` COMMENT "自增id",
  `app_report_id`,
  `platform` COMMENT "1 安卓2ios",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间utc8",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间utc8",
  `device_id` COMMENT "安卓:deviceId iOS:idfa",
  `campaign_name` COMMENT "广告系列名称",
  `campaign_id` COMMENT "广告系列id",
  `adset_id` COMMENT "广告主id",
  `ff_adid` COMMENT "落地页id",
  `idfa` COMMENT "Idea",
  `short_play_code` COMMENT "短剧code",
  `gaid` COMMENT "安卓gaid",
  `namespace` COMMENT "app包名",
  `locale` COMMENT "操作系统语言",
  `app_version` COMMENT "app版本号",
  `name` COMMENT "应用名",
  `is_match` COMMENT "是否已匹配归因1 是2否",
  `first_install` COMMENT "1是2否",
  `trace_id` COMMENT "请求id",
  `system_version` COMMENT "系统版本号",
  `device_info` COMMENT "deviceInfo",
  `report_type` COMMENT "1表示回传全部 2表示回传首次",
  `external_id` COMMENT "external_id",
  `user_id` COMMENT "用户id",
  `is_stat_report` COMMENT "统计报表使用 0 不使用 1 使用",
  `is_valid_report_v3` COMMENT "v3版本报表中是否有效 1 有效",
  `utm_source` COMMENT "广告渠道标识",
  `is_net_alliance` COMMENT "是否网盟用户： 1 是",
  `ad_id` COMMENT "广告id",
  `cp_channel` COMMENT "渠道",
  `cp_invest` COMMENT "投放方式",
  `cp_campaign_name` COMMENT "投放名称",
  `cp_account_id` COMMENT "广告账号ID",
  `cp_optimizer` COMMENT "优化师",
  `cp_optimizer_group_id` COMMENT "优化师分组ID",
  `cp_group_leader_type` COMMENT "组员类别：1 组长 0成员",
  `cp_role_type` COMMENT "角色类型：1优化师 2设计师",
  `cp_short_play_id` COMMENT "短剧id",
  `cp_short_play_code` COMMENT "短剧编号",
  `is_valid_report_v5` COMMENT "v5版本报表中是否有效 1 有效",
  `app_open_type` COMMENT "安装完后app打开类型"
) AS
SELECT date(hours_add(`ods`.`a`.`create_time`, 8)) AS `dt`, `ods`.`a`.`id`, `ods`.`a`.`app_report_id`, lower(`ods`.`a`.`platform`) AS `platform`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`device_id`, `ods`.`a`.`campaign_name`, `ods`.`a`.`campaign_id`, `ods`.`a`.`adset_id`, `ods`.`a`.`ff_adid`, `ods`.`a`.`idfa`, `ods`.`a`.`short_play_id` AS `short_play_code`, `ods`.`a`.`gaid`, `ods`.`a`.`namespace`, `ods`.`a`.`locale`, `ods`.`a`.`app_version`, `ods`.`a`.`name`, `ods`.`a`.`is_match`, `ods`.`a`.`first_install`, `ods`.`a`.`trace_id`, `ods`.`a`.`system_version`, `ods`.`a`.`device_info`, `ods`.`a`.`report_type`, `ods`.`a`.`external_id`, `ods`.`a`.`user_id`, `ods`.`a`.`is_stat_report`, `ods`.`a`.`is_valid_report_v3`, `ods`.`a`.`utm_source`, `ods`.`a`.`is_net_alliance`, `ods`.`a`.`ad_id`, `ods`.`b`.`channel` AS `cp_channel`, `ods`.`b`.`invest` AS `cp_invest`, `ods`.`b`.`campaign_name` AS `cp_campaign_name`, `ods`.`b`.`account_id` AS `cp_account_id`, `ods`.`b`.`optimizer` AS `cp_optimizer`, `ods`.`c`.`optimizer_group_id`, `ods`.`c`.`group_leader_type`, `ods`.`c`.`role_type`, `ods`.`b`.`short_play_id` AS `cp_short_play_id`, `ods`.`b`.`short_play_code` AS `cp_short_play_code`, `ods`.`a`.`is_valid_report_v5`, `ods`.`a`.`app_open_type`
FROM `ods`.`ods_bs_ad_match` AS `a` LEFT OUTER JOIN `ods`.`ods_mg_campaign` AS `b` ON `ods`.`a`.`campaign_id` = `ods`.`b`.`campaign_id` LEFT OUTER JOIN `ods`.`ods_mg_optimizer` AS `c` ON `ods`.`b`.`optimizer` = `ods`.`c`.`optimizer_short_name`
WHERE (NOT (`ods`.`a`.`campaign_id` LIKE '%{{campaign.id}}%')) AND (`ods`.`a`.`device_id` NOT IN ('CE436EE1-EE4F-4A88-AF88-3F20BF8DA0B7-CE24DC61D5-4A0134B603', 'd685b98befe3ab906b383130ee27c58f', '31A776BF-D9B2-4EF0-944F-A654FC00553B-3D103D2A1D-4919BFAB7E', '20b6e5672742c4d28d5e95584cb7edb8', 'cb904958e8b10994857f669d4b57e9f6', '8CE0812F-DFD7-461E-9DDA-6BDC3CF811F6-8D1593D920-4921C0F56E'));

-- ── dwd.dwd_ad_bs_ad_match_view_bak ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_ad_bs_ad_match_view_bak`
(
  `dt` COMMENT "create_time日期",
  `id` COMMENT "自增id",
  `app_report_id`,
  `platform` COMMENT "1 安卓2ios",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间utc8",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间utc8",
  `device_id` COMMENT "安卓:deviceId iOS:idfa",
  `campaign_name` COMMENT "广告系列名称",
  `campaign_id` COMMENT "广告系列id",
  `adset_id` COMMENT "广告主id",
  `ff_adid` COMMENT "落地页id",
  `idfa` COMMENT "Idea",
  `short_play_code` COMMENT "短剧code",
  `gaid` COMMENT "安卓gaid",
  `namespace` COMMENT "app包名",
  `locale` COMMENT "操作系统语言",
  `app_version` COMMENT "app版本号",
  `name` COMMENT "应用名",
  `is_match` COMMENT "是否已匹配归因1 是2否",
  `first_install` COMMENT "1是2否",
  `trace_id` COMMENT "请求id",
  `system_version` COMMENT "系统版本号",
  `device_info` COMMENT "deviceInfo",
  `report_type` COMMENT "1表示回传全部 2表示回传首次",
  `external_id` COMMENT "external_id",
  `user_id` COMMENT "用户id",
  `is_stat_report` COMMENT "统计报表使用 0 不使用 1 使用",
  `is_valid_report_v3` COMMENT "v3版本报表中是否有效 1 有效",
  `utm_source` COMMENT "广告渠道标识",
  `is_net_alliance` COMMENT "是否网盟用户： 1 是",
  `ad_id` COMMENT "广告id",
  `cp_channel` COMMENT "渠道",
  `cp_invest` COMMENT "投放方式",
  `cp_campaign_name` COMMENT "投放名称",
  `cp_account_id` COMMENT "广告账号ID",
  `cp_optimizer` COMMENT "优化师",
  `cp_optimizer_group_id` COMMENT "优化师分组ID",
  `cp_group_leader_type` COMMENT "组员类别：1 组长 0成员",
  `cp_role_type` COMMENT "角色类型：1优化师 2设计师",
  `cp_short_play_id` COMMENT "短剧id",
  `cp_short_play_code` COMMENT "短剧编号"
) AS
SELECT date(hours_add(`ods`.`a`.`create_time`, 8)) AS `dt`, `ods`.`a`.`id`, `ods`.`a`.`app_report_id`, lower(`ods`.`a`.`platform`) AS `platform`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`device_id`, `ods`.`a`.`campaign_name`, `ods`.`a`.`campaign_id`, `ods`.`a`.`adset_id`, `ods`.`a`.`ff_adid`, `ods`.`a`.`idfa`, `ods`.`a`.`short_play_id` AS `short_play_code`, `ods`.`a`.`gaid`, `ods`.`a`.`namespace`, `ods`.`a`.`locale`, `ods`.`a`.`app_version`, `ods`.`a`.`name`, `ods`.`a`.`is_match`, `ods`.`a`.`first_install`, `ods`.`a`.`trace_id`, `ods`.`a`.`system_version`, `ods`.`a`.`device_info`, `ods`.`a`.`report_type`, `ods`.`a`.`external_id`, `ods`.`a`.`user_id`, `ods`.`a`.`is_stat_report`, `ods`.`a`.`is_valid_report_v3`, `ods`.`a`.`utm_source`, `ods`.`a`.`is_net_alliance`, `ods`.`a`.`ad_id`, `ods`.`b`.`channel` AS `cp_channel`, `ods`.`b`.`invest` AS `cp_invest`, `ods`.`b`.`campaign_name` AS `cp_campaign_name`, `ods`.`b`.`account_id` AS `cp_account_id`, `ods`.`b`.`optimizer` AS `cp_optimizer`, `ods`.`c`.`optimizer_group_id`, `ods`.`c`.`group_leader_type`, `ods`.`c`.`role_type`, `ods`.`b`.`short_play_id` AS `cp_short_play_id`, `ods`.`b`.`short_play_code` AS `cp_short_play_code`
FROM `ods`.`ods_bs_ad_match` AS `a` LEFT OUTER JOIN `ods`.`ods_mg_campaign` AS `b` ON `ods`.`a`.`campaign_id` = `ods`.`b`.`campaign_id` LEFT OUTER JOIN `ods`.`ods_mg_optimizer` AS `c` ON `ods`.`b`.`optimizer` = `ods`.`c`.`optimizer_short_name`
WHERE ((NOT (`ods`.`a`.`campaign_id` REGEXP '[^0-9]')) OR (`ods`.`a`.`campaign_id` LIKE '%loklok%')) AND (`ods`.`a`.`device_id` NOT IN ('CE436EE1-EE4F-4A88-AF88-3F20BF8DA0B7-CE24DC61D5-4A0134B603', 'd685b98befe3ab906b383130ee27c58f', '31A776BF-D9B2-4EF0-944F-A654FC00553B-3D103D2A1D-4919BFAB7E', '20b6e5672742c4d28d5e95584cb7edb8', 'cb904958e8b10994857f669d4b57e9f6', '8CE0812F-DFD7-461E-9DDA-6BDC3CF811F6-8D1593D920-4921C0F56E'));

-- ── dwd.dwd_ad_incentive_ad_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_ad_incentive_ad_view`
(
  `id`,
  `user_id` COMMENT "用户id",
  `dt` COMMENT "日期(天)",
  `ad_today_times` COMMENT "当天曝光次数",
  `ad_total_times` COMMENT "历史曝光次数",
  `ad3_day_times` COMMENT "3天曝光次数",
  `ad7_day_times` COMMENT "7天曝光次数",
  `ad30_day_times` COMMENT "30天曝光次数",
  `is_last` COMMENT "是否用户的最后一条"
) AS
SELECT `ods`.`ods_bs_incentive_ad`.`id`, `ods`.`ods_bs_incentive_ad`.`user_id`, `ods`.`ods_bs_incentive_ad`.`date` AS `dt`, `ods`.`ods_bs_incentive_ad`.`ad_today_times`, `ods`.`ods_bs_incentive_ad`.`ad_total_times`, `ods`.`ods_bs_incentive_ad`.`ad3_day_times`, `ods`.`ods_bs_incentive_ad`.`ad7_day_times`, `ods`.`ods_bs_incentive_ad`.`ad30_day_times`, `ods`.`ods_bs_incentive_ad`.`is_last`
FROM `ods`.`ods_bs_incentive_ad`;

-- ── dwd.dwd_ad_mg_ad_daily_report_hourly_view ──────────────────────────────────────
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

-- ── dwd.dwd_ad_mg_ad_daily_report_view ──────────────────────────────────────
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

-- ── dwd.dwd_ad_mg_admob_income_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_ad_mg_admob_income_view`
(
  `dt` COMMENT "stat_date 日期utc8,主要用此字段来统计数据",
  `id` COMMENT "主键ID",
  `country` COMMENT "投放国家",
  `app` COMMENT "应用ID",
  `platform` COMMENT "操作系统平台",
  `ad_unit` COMMENT "广告单元id",
  `estimated_earnings` COMMENT "AdMob 发布商的估算收入",
  `create_time` COMMENT "创建时间-落数据库时间（通常没用）",
  `update_time` COMMENT "更新时间"
) AS
SELECT `ods`.`ods_mg_admob_income`.`stat_date` AS `dt`, `ods`.`ods_mg_admob_income`.`id`, `ods`.`ods_mg_admob_income`.`country`, `ods`.`ods_mg_admob_income`.`app`, `ods`.`ods_mg_admob_income`.`platform`, `ods`.`ods_mg_admob_income`.`ad_unit`, `ods`.`ods_mg_admob_income`.`estimated_earnings`, hours_add(`ods`.`ods_mg_admob_income`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_mg_admob_income`.`update_time`, 8) AS `update_time`
FROM `ods`.`ods_mg_admob_income`;

-- ── dwd.dwd_ad_mg_click_ad_lp_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_ad_mg_click_ad_lp_view`
(
  `dt` COMMENT "create_time日期 utc8",
  `id`,
  `day` COMMENT "分区",
  `platform` COMMENT "1 安卓2ios",
  `create_time` COMMENT "点击时间",
  `campaign_id`,
  `event_type` COMMENT "1 页面打开 2点击按钮 3跳转",
  `country_code` COMMENT "区域编码",
  `ad_id` COMMENT "广告id",
  `ad_set_id` COMMENT "广告系列id",
  `campaign_name` COMMENT "campaignname",
  `click_time` COMMENT "点击时间",
  `intranet_ip`,
  `ip_source`,
  `page_type`,
  `public_ip`,
  `referer`,
  `request_id`,
  `resolution_ratio`,
  `short_play_id`,
  `ua`,
  `update_time`,
  `utm_source`
) AS
SELECT date(hours_add(`ods`.`ods_mg_click_ad_lp`.`create_time`, 8)) AS `dt`, `ods`.`ods_mg_click_ad_lp`.`id`, `ods`.`ods_mg_click_ad_lp`.`day`, `ods`.`ods_mg_click_ad_lp`.`platform`, hours_add(`ods`.`ods_mg_click_ad_lp`.`create_time`, 8) AS `hours_add(create_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`campaign_id`, `ods`.`ods_mg_click_ad_lp`.`event_type`, `ods`.`ods_mg_click_ad_lp`.`country_code`, `ods`.`ods_mg_click_ad_lp`.`ad_id`, `ods`.`ods_mg_click_ad_lp`.`ad_set_id`, `ods`.`ods_mg_click_ad_lp`.`campaign_name`, hours_add(`ods`.`ods_mg_click_ad_lp`.`click_time`, 8) AS `hours_add(click_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`intranet_ip`, `ods`.`ods_mg_click_ad_lp`.`ip_source`, `ods`.`ods_mg_click_ad_lp`.`page_type`, `ods`.`ods_mg_click_ad_lp`.`public_ip`, `ods`.`ods_mg_click_ad_lp`.`referer`, `ods`.`ods_mg_click_ad_lp`.`request_id`, `ods`.`ods_mg_click_ad_lp`.`resolution_ratio`, `ods`.`ods_mg_click_ad_lp`.`short_play_id`, `ods`.`ods_mg_click_ad_lp`.`ua`, hours_add(`ods`.`ods_mg_click_ad_lp`.`update_time`, 8) AS `hours_add(update_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`utm_source`
FROM `ods`.`ods_mg_click_ad_lp`
WHERE NOT (`ods`.`ods_mg_click_ad_lp`.`campaign_id` REGEXP '[^0-9]');

-- ── dwd.dwd_ad_mg_click_ad_lp_view_bak ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_ad_mg_click_ad_lp_view_bak`
(
  `dt` COMMENT "create_time日期 utc8",
  `id`,
  `day` COMMENT "分区",
  `platform` COMMENT "1 安卓2ios",
  `create_time` COMMENT "点击时间",
  `campaign_id`,
  `event_type` COMMENT "1 页面打开 2点击按钮 3跳转",
  `country_code` COMMENT "区域编码",
  `ad_id` COMMENT "广告id",
  `ad_set_id` COMMENT "广告系列id",
  `campaign_name` COMMENT "campaignname",
  `click_time` COMMENT "点击时间",
  `intranet_ip`,
  `ip_source`,
  `page_type`,
  `public_ip`,
  `referer`,
  `request_id`,
  `resolution_ratio`,
  `short_play_id`,
  `ua`,
  `update_time`,
  `utm_source`
) AS
SELECT date(hours_add(`ods`.`ods_mg_click_ad_lp`.`create_time`, 8)) AS `dt`, `ods`.`ods_mg_click_ad_lp`.`id`, `ods`.`ods_mg_click_ad_lp`.`day`, `ods`.`ods_mg_click_ad_lp`.`platform`, hours_add(`ods`.`ods_mg_click_ad_lp`.`create_time`, 8) AS `hours_add(create_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`campaign_id`, `ods`.`ods_mg_click_ad_lp`.`event_type`, `ods`.`ods_mg_click_ad_lp`.`country_code`, `ods`.`ods_mg_click_ad_lp`.`ad_id`, `ods`.`ods_mg_click_ad_lp`.`ad_set_id`, `ods`.`ods_mg_click_ad_lp`.`campaign_name`, hours_add(`ods`.`ods_mg_click_ad_lp`.`click_time`, 8) AS `hours_add(click_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`intranet_ip`, `ods`.`ods_mg_click_ad_lp`.`ip_source`, `ods`.`ods_mg_click_ad_lp`.`page_type`, `ods`.`ods_mg_click_ad_lp`.`public_ip`, `ods`.`ods_mg_click_ad_lp`.`referer`, `ods`.`ods_mg_click_ad_lp`.`request_id`, `ods`.`ods_mg_click_ad_lp`.`resolution_ratio`, `ods`.`ods_mg_click_ad_lp`.`short_play_id`, `ods`.`ods_mg_click_ad_lp`.`ua`, hours_add(`ods`.`ods_mg_click_ad_lp`.`update_time`, 8) AS `hours_add(update_time, 8)`, `ods`.`ods_mg_click_ad_lp`.`utm_source`
FROM `ods`.`ods_mg_click_ad_lp`
WHERE NOT (`ods`.`ods_mg_click_ad_lp`.`campaign_id` REGEXP '[^0-9]');

-- ── dwd.dwd_ad_mg_material_daily_report_view ──────────────────────────────────────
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

-- ── dwd.dwd_ad_tiktok_iaa_campaign_report_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_ad_tiktok_iaa_campaign_report_view`
(
  `dt` COMMENT "stat_time_day 日期字段",
  `id` COMMENT "主键ID",
  `account_id` COMMENT "广告主账号ID",
  `account_name` COMMENT "广告主账号名称",
  `country_code` COMMENT "投放国家",
  `campaign_id` COMMENT "推广系列Id",
  `campaign_name` COMMENT "推广系列名称",
  `campaign_budget` COMMENT "推广系列预算",
  `spend` COMMENT "总消耗",
  `cpc` COMMENT "每次点击平均花费金额",
  `cpm` COMMENT "cpm",
  `impressions` COMMENT "展示数",
  `gross_impressions` COMMENT "总展示数（包括无效展示）",
  `clicks` COMMENT "点击量",
  `ctr` COMMENT "点击量/展示次数",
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
  `ad_income_day0` COMMENT "Day0广告收入",
  `ad_income_day6` COMMENT "Day6广告收入",
  `ad_income_day13` COMMENT "Day13广告收入",
  `create_time` COMMENT "创建时间utc8",
  `update_time` COMMENT "更新时间utc8"
) AS
SELECT `ods`.`ods_tiktok_iaa_campaign_report`.`stat_time_day` AS `dt`, `ods`.`ods_tiktok_iaa_campaign_report`.`id`, `ods`.`ods_tiktok_iaa_campaign_report`.`account_id`, `ods`.`ods_tiktok_iaa_campaign_report`.`account_name`, `ods`.`ods_tiktok_iaa_campaign_report`.`country_code`, `ods`.`ods_tiktok_iaa_campaign_report`.`campaign_id`, `ods`.`ods_tiktok_iaa_campaign_report`.`campaign_name`, `ods`.`ods_tiktok_iaa_campaign_report`.`campaign_budget`, CAST(`ods`.`ods_tiktok_iaa_campaign_report`.`spend` AS DOUBLE) AS `spend`, CAST(`ods`.`ods_tiktok_iaa_campaign_report`.`cpc` AS DOUBLE) AS `cpc`, CAST(`ods`.`ods_tiktok_iaa_campaign_report`.`cpm` AS DOUBLE) AS `cpm`, `ods`.`ods_tiktok_iaa_campaign_report`.`impressions`, `ods`.`ods_tiktok_iaa_campaign_report`.`gross_impressions`, `ods`.`ods_tiktok_iaa_campaign_report`.`clicks`, CAST(`ods`.`ods_tiktok_iaa_campaign_report`.`ctr` AS DOUBLE) AS `ctr`, `ods`.`ods_tiktok_iaa_campaign_report`.`reach`, CAST(`ods`.`ods_tiktok_iaa_campaign_report`.`cost_per_1000_reached` AS DOUBLE) AS `cost_per_1000_reached`, `ods`.`ods_tiktok_iaa_campaign_report`.`currency`, `ods`.`ods_tiktok_iaa_campaign_report`.`video_play_actions`, `ods`.`ods_tiktok_iaa_campaign_report`.`video_watched_2s`, `ods`.`ods_tiktok_iaa_campaign_report`.`video_watched_6s`, `ods`.`ods_tiktok_iaa_campaign_report`.`average_video_play`, `ods`.`ods_tiktok_iaa_campaign_report`.`average_video_play_per_user`, `ods`.`ods_tiktok_iaa_campaign_report`.`video_views_p25`, `ods`.`ods_tiktok_iaa_campaign_report`.`video_views_p50`, `ods`.`ods_tiktok_iaa_campaign_report`.`video_views_p75`, `ods`.`ods_tiktok_iaa_campaign_report`.`video_views_p100`, `ods`.`ods_tiktok_iaa_campaign_report`.`engaged_view`, `ods`.`ods_tiktok_iaa_campaign_report`.`engaged_view_15s`, `ods`.`ods_tiktok_iaa_campaign_report`.`ad_income_day0`, `ods`.`ods_tiktok_iaa_campaign_report`.`ad_income_day6`, `ods`.`ods_tiktok_iaa_campaign_report`.`ad_income_day13`, hours_add(`ods`.`ods_tiktok_iaa_campaign_report`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`ods_tiktok_iaa_campaign_report`.`update_time`, 8) AS `update_time`
FROM `ods`.`ods_tiktok_iaa_campaign_report`;

-- ── dwd.dwd_bs_marketing_points_ranking_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_bs_marketing_points_ranking_view`
(
  `dt` COMMENT "业务日 date(create_time UTC+8)",
  `id` COMMENT "快照行主键",
  `create_time` COMMENT "创建时间(UTC+8)",
  `create_by` COMMENT "创建人",
  `update_time` COMMENT "更新时间(UTC+8)",
  `update_by` COMMENT "修改人",
  `leaderboard_id` COMMENT "统一排行榜ID",
  `user_id` COMMENT "用户ID",
  `nick_name` COMMENT "用户昵称(冗余)",
  `head_picture_url` COMMENT "用户头像(冗余)",
  `user_type` COMMENT "是否机器人 0否 1是",
  `is_robot` COMMENT "是否机器人(便于过滤)",
  `total_points` COMMENT "榜内累计总积分",
  `first_top200` COMMENT "首次进入200名 0否 1是",
  `first_top3` COMMENT "首次进入前3名 0否 1是",
  `first_max_display_rank` COMMENT "首次进入最大显示榜单数 0否 1是",
  `first_min_display_rank` COMMENT "首次进入最小显示榜单数 0否 1是",
  `is_show` COMMENT "是否在榜展示 0否 1是",
  `lb_leaderboard_name` COMMENT "榜维-榜名称",
  `lb_business_type_name` COMMENT "榜维-业务类型中文名",
  `lb_points_start_time` COMMENT "榜维-积分统计开始(UTC+8)",
  `lb_points_end_time` COMMENT "榜维-积分统计结束(UTC+8)"
) AS
SELECT date(hours_add(`ods`.`s`.`create_time`, 8)) AS `dt`, `ods`.`s`.`id`, hours_add(`ods`.`s`.`create_time`, 8) AS `create_time`, `ods`.`s`.`create_by`, hours_add(`ods`.`s`.`update_time`, 8) AS `update_time`, `ods`.`s`.`update_by`, `ods`.`s`.`leaderboard_id`, `ods`.`s`.`user_id`, `ods`.`s`.`nick_name`, `ods`.`s`.`head_picture_url`, `ods`.`s`.`user_type`, (ifnull(`ods`.`s`.`user_type`, 0)) = 1 AS `is_robot`, `ods`.`s`.`total_points`, `ods`.`s`.`first_top200`, `ods`.`s`.`first_top3`, `ods`.`s`.`first_max_display_rank`, `ods`.`s`.`first_min_display_rank`, `ods`.`s`.`is_show`, `dim`.`lb`.`leaderboard_name` AS `lb_leaderboard_name`, `dim`.`lb`.`business_type_name` AS `lb_business_type_name`, `dim`.`lb`.`points_start_time` AS `lb_points_start_time`, `dim`.`lb`.`points_end_time` AS `lb_points_end_time`
FROM `ods`.`ods_bs_marketing_points_ranking` AS `s` LEFT OUTER JOIN `dim`.`dim_mg_points_ranking_view` AS `lb` ON `ods`.`s`.`leaderboard_id` = `dim`.`lb`.`leaderboard_id`
WHERE (ifnull(`ods`.`s`.`del_flag`, 0)) = 0;

-- ── dwd.dwd_bs_marketing_points_record_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_bs_marketing_points_record_view`
(
  `dt` COMMENT "业务日 date(create_time UTC+8)",
  `id` COMMENT "流水主键",
  `create_time` COMMENT "流水创建时间(UTC+8)",
  `create_by` COMMENT "创建人",
  `update_time` COMMENT "更新时间(UTC+8)",
  `update_by` COMMENT "修改人",
  `leaderboard_id` COMMENT "统一排行榜ID",
  `activity_id` COMMENT "活动ID(暂无活动维则透传)",
  `user_id` COMMENT "用户ID",
  `nick_name` COMMENT "用户昵称(ODS冗余)",
  `head_picture_url` COMMENT "用户头像URL(ODS冗余)",
  `user_type` COMMENT "是否机器人 0否 1是",
  `is_robot` COMMENT "是否机器人(便于过滤)",
  `point_type` COMMENT "积分大类",
  `sub_point_type` COMMENT "积分子类",
  `point_variable` COMMENT "积分参数(流水侧原值)",
  `points_value` COMMENT "本笔积分变动值",
  `business_field` COMMENT "业务扩展字段",
  `points_config_id` COMMENT "关联积分任务配置ID",
  `point_type_name` COMMENT "积分大类中文名",
  `sub_point_type_name` COMMENT "积分子类中文名",
  `point_variable_name` COMMENT "积分参数中文释义",
  `cfg_marketing_link_id` COMMENT "配置维-营销链接ID",
  `cfg_rule_points_value` COMMENT "配置维-规则积分值",
  `cfg_upper_limit_switch` COMMENT "配置维-单日上限开关",
  `cfg_upper_limit_value` COMMENT "配置维-单日上限值",
  `cfg_sub_point_type_name` COMMENT "配置维-子类中文名",
  `ml_link_title` COMMENT "配置维-营销链接标题",
  `ml_page_title` COMMENT "配置维-落地页标题",
  `ml_link_url` COMMENT "配置维-链接URL",
  `ml_language` COMMENT "配置维-语言",
  `ml_status` COMMENT "配置维-链接状态",
  `ml_share_main_title` COMMENT "配置维-分享主标题",
  `ml_share_sub_title` COMMENT "配置维-分享副标题",
  `ml_snow_id` COMMENT "配置维-营销链接snow_id",
  `user_reg_dt` COMMENT "用户注册日(来自 dim_user_account)",
  `user_country_code` COMMENT "用户国家码",
  `user_platform` COMMENT "用户平台",
  `user_short_play_id` COMMENT "用户维度短剧ID",
  `lb_leaderboard_name` COMMENT "榜维-榜名称",
  `lb_business_type` COMMENT "榜维-业务类型码",
  `lb_business_type_name` COMMENT "榜维-业务类型中文名",
  `lb_points_start_time` COMMENT "榜维-积分统计开始(UTC+8)",
  `lb_points_end_time` COMMENT "榜维-积分统计结束(UTC+8)",
  `sub_real_dollar` COMMENT "关联订阅实付美元(business_field→订阅行 id，见 dwd_bs_subscription_user_line_view)",
  `act_ml_link_title` COMMENT "活动链接标题(activity_id=mg_marketing_link.id)",
  `act_ml_page_title` COMMENT "活动落地页标题"
) AS
SELECT date(hours_add(`ods`.`a`.`create_time`, 8)) AS `dt`, `ods`.`a`.`id`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`update_by`, `ods`.`a`.`leaderboard_id`, `ods`.`a`.`activity_id`, `ods`.`a`.`user_id`, `ods`.`a`.`nick_name`, `ods`.`a`.`head_picture_url`, `ods`.`a`.`user_type`, (ifnull(`ods`.`a`.`user_type`, 0)) = 1 AS `is_robot`, `ods`.`a`.`point_type`, `ods`.`a`.`sub_point_type`, `ods`.`a`.`point_variable`, `ods`.`a`.`points_value`, `ods`.`a`.`business_field`, `ods`.`a`.`points_config_id`, CASE `ods`.`a`.`point_type` WHEN 0 THEN '机器人加分' WHEN 1 THEN '用户活跃' WHEN 2 THEN '完成任务' WHEN 3 THEN '观看激励' WHEN 4 THEN '开通续费VIP' WHEN 5 THEN '内购充值' ELSE '其他' END AS `point_type_name`, CASE `ods`.`a`.`sub_point_type` WHEN 0 THEN '机器人固定加分' WHEN 1 THEN '机器人超出指定排名加分' WHEN 101 THEN '每日签到' WHEN 102 THEN '点赞收藏剧集' WHEN 201 THEN '完成新手任务' WHEN 202 THEN '完成全部每日任务' WHEN 301 THEN '观看指定短剧10集' WHEN 302 THEN '观看剧集数' WHEN 303 THEN '观看整部剧' WHEN 401 THEN '周卡' WHEN 402 THEN '月卡' WHEN 403 THEN '年卡' WHEN 501 THEN '内购商品按支付金额' ELSE (concat('未知_', CAST(`ods`.`a`.`sub_point_type` AS VARCHAR))) END AS `sub_point_type_name`, CASE `ods`.`a`.`point_variable` WHEN 40101 THEN '按开通续费计' WHEN 40102 THEN '按支付金额计' WHEN 50101 THEN '按支付金额计' WHEN 50102 THEN '按单笔9.99美元' WHEN 50103 THEN '按单笔49.99美元' WHEN 50104 THEN '按单笔99.99美元' ELSE (concat('其他_', CAST(`ods`.`a`.`point_variable` AS VARCHAR))) END AS `point_variable_name`, `dim`.`cfg`.`marketing_link_id` AS `cfg_marketing_link_id`, `dim`.`cfg`.`config_points_value` AS `cfg_rule_points_value`, `dim`.`cfg`.`upper_limit_switch` AS `cfg_upper_limit_switch`, `dim`.`cfg`.`upper_limit_value` AS `cfg_upper_limit_value`, `dim`.`cfg`.`sub_point_type_name` AS `cfg_sub_point_type_name`, `dim`.`cfg`.`ml_link_title`, `dim`.`cfg`.`ml_page_title`, `dim`.`cfg`.`ml_link_url`, `dim`.`cfg`.`ml_language`, `dim`.`cfg`.`ml_status`, `dim`.`cfg`.`ml_share_main_title`, `dim`.`cfg`.`ml_share_sub_title`, `dim`.`cfg`.`ml_snow_id`, `dim`.`acc`.`dt` AS `user_reg_dt`, `dim`.`acc`.`country_code` AS `user_country_code`, `dim`.`acc`.`platform` AS `user_platform`, `dim`.`acc`.`short_play_id` AS `user_short_play_id`, `dim`.`lb`.`leaderboard_name` AS `lb_leaderboard_name`, `dim`.`lb`.`business_type` AS `lb_business_type`, `dim`.`lb`.`business_type_name` AS `lb_business_type_name`, `dim`.`lb`.`points_start_time` AS `lb_points_start_time`, `dim`.`lb`.`points_end_time` AS `lb_points_end_time`, `dwd`.`sub`.`real_dollar` AS `sub_real_dollar`, `dim`.`act_ml`.`link_title` AS `act_ml_link_title`, `dim`.`act_ml`.`page_title` AS `act_ml_page_title`
FROM `ods`.`ods_bs_marketing_points_record` AS `a` LEFT OUTER JOIN `dim`.`dim_bs_marketing_points_config_view` AS `cfg` ON `ods`.`a`.`points_config_id` = `dim`.`cfg`.`id` LEFT OUTER JOIN `dim`.`dim_mg_points_ranking_view` AS `lb` ON `ods`.`a`.`leaderboard_id` = `dim`.`lb`.`leaderboard_id` LEFT OUTER JOIN `dim`.`dim_user_account_view` AS `acc` ON `ods`.`a`.`user_id` = `dim`.`acc`.`user_id` LEFT OUTER JOIN `dwd`.`dwd_trade_subscription_user_view` AS `sub` ON (`ods`.`a`.`user_id` = `dwd`.`sub`.`user_id`) AND ((CAST((trim(`ods`.`a`.`business_field`)) AS BIGINT)) = `dwd`.`sub`.`id`) LEFT OUTER JOIN `dim`.`dim_mg_marketing_link_view` AS `act_ml` ON `ods`.`a`.`activity_id` = `dim`.`act_ml`.`id`
WHERE (ifnull(`ods`.`a`.`del_flag`, 0)) = 0;

-- ── dwd.dwd_bs_order_research_all ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_bs_order_research_all`
(
  `id`,
  `sku_id`,
  `pay_amount`,
  `create_by`,
  `create_time`,
  `update_by`,
  `update_time`,
  `remark`,
  `user_id`,
  `order_no`,
  `pay_time`,
  `order_status`,
  `sku_type`,
  `platform`,
  `coins`,
  `give_coins`,
  `is_test`,
  `report`,
  `naturally_install`,
  `currency`,
  `quantity`,
  `pay_token`,
  `signature`,
  `dollar`,
  `is_retain`,
  `given_coin_type`,
  `client_version`,
  `config_version`,
  `external_id`,
  `utm_source`,
  `match_source`,
  `order_type`,
  `campaign_id`,
  `ad_match_id`,
  `short_play_id`,
  `episode`,
  `del_flag`,
  `real_dollar_net`,
  `fee_rate`,
  `language_code`,
  `coupon_id`,
  `campaign_id_v5`,
  `ad_match_id_v5`,
  `strategy_id`,
  `activity_id`,
  `country_code`,
  `product_id`,
  `sku1_id`
) AS
SELECT `dwd`.`dwd_bs_order_research`.`id`, `dwd`.`dwd_bs_order_research`.`sku_id`, `dwd`.`dwd_bs_order_research`.`pay_amount`, `dwd`.`dwd_bs_order_research`.`create_by`, `dwd`.`dwd_bs_order_research`.`create_time`, `dwd`.`dwd_bs_order_research`.`update_by`, `dwd`.`dwd_bs_order_research`.`update_time`, `dwd`.`dwd_bs_order_research`.`remark`, `dwd`.`dwd_bs_order_research`.`user_id`, `dwd`.`dwd_bs_order_research`.`order_no`, `dwd`.`dwd_bs_order_research`.`pay_time`, `dwd`.`dwd_bs_order_research`.`order_status`, `dwd`.`dwd_bs_order_research`.`sku_type`, `dwd`.`dwd_bs_order_research`.`platform`, `dwd`.`dwd_bs_order_research`.`coins`, `dwd`.`dwd_bs_order_research`.`give_coins`, `dwd`.`dwd_bs_order_research`.`is_test`, `dwd`.`dwd_bs_order_research`.`report`, `dwd`.`dwd_bs_order_research`.`naturally_install`, `dwd`.`dwd_bs_order_research`.`currency`, `dwd`.`dwd_bs_order_research`.`quantity`, `dwd`.`dwd_bs_order_research`.`pay_token`, `dwd`.`dwd_bs_order_research`.`signature`, `dwd`.`dwd_bs_order_research`.`dollar`, `dwd`.`dwd_bs_order_research`.`is_retain`, `dwd`.`dwd_bs_order_research`.`given_coin_type`, `dwd`.`dwd_bs_order_research`.`client_version`, `dwd`.`dwd_bs_order_research`.`config_version`, `dwd`.`dwd_bs_order_research`.`external_id`, `dwd`.`dwd_bs_order_research`.`utm_source`, `dwd`.`dwd_bs_order_research`.`match_source`, `dwd`.`dwd_bs_order_research`.`order_type`, `dwd`.`dwd_bs_order_research`.`campaign_id`, `dwd`.`dwd_bs_order_research`.`ad_match_id`, `dwd`.`dwd_bs_order_research`.`short_play_id`, `dwd`.`dwd_bs_order_research`.`episode`, `dwd`.`dwd_bs_order_research`.`del_flag`, `dwd`.`dwd_bs_order_research`.`real_dollar_net`, `dwd`.`dwd_bs_order_research`.`fee_rate`, `dwd`.`dwd_bs_order_research`.`language_code`, `dwd`.`dwd_bs_order_research`.`coupon_id`, `dwd`.`dwd_bs_order_research`.`campaign_id_v5`, `dwd`.`dwd_bs_order_research`.`ad_match_id_v5`, `dwd`.`dwd_bs_order_research`.`strategy_id`, `dwd`.`dwd_bs_order_research`.`activity_id`, `dwd`.`dwd_bs_order_research`.`country_code`, `dwd`.`dwd_bs_order_research`.`product_id`, `dwd`.`dwd_bs_order_research`.`sku1_id`
FROM `dwd`.`dwd_bs_order_research`
WHERE (date(hours_add(`dwd`.`dwd_bs_order_research`.`pay_time`, 8))) <= '2025-12-31' UNION ALL SELECT `ods`.`ods_bs_order`.`id`, `ods`.`ods_bs_order`.`sku_id`, `ods`.`ods_bs_order`.`pay_amount`, `ods`.`ods_bs_order`.`create_by`, `ods`.`ods_bs_order`.`create_time`, `ods`.`ods_bs_order`.`update_by`, `ods`.`ods_bs_order`.`update_time`, `ods`.`ods_bs_order`.`remark`, `ods`.`ods_bs_order`.`user_id`, `ods`.`ods_bs_order`.`order_no`, `ods`.`ods_bs_order`.`pay_time`, `ods`.`ods_bs_order`.`order_status`, `ods`.`ods_bs_order`.`sku_type`, `ods`.`ods_bs_order`.`platform`, `ods`.`ods_bs_order`.`coins`, `ods`.`ods_bs_order`.`give_coins`, `ods`.`ods_bs_order`.`is_test`, `ods`.`ods_bs_order`.`report`, `ods`.`ods_bs_order`.`naturally_install`, `ods`.`ods_bs_order`.`currency`, `ods`.`ods_bs_order`.`quantity`, `ods`.`ods_bs_order`.`pay_token`, `ods`.`ods_bs_order`.`signature`, `ods`.`ods_bs_order`.`dollar`, `ods`.`ods_bs_order`.`is_retain`, `ods`.`ods_bs_order`.`given_coin_type`, `ods`.`ods_bs_order`.`client_version`, `ods`.`ods_bs_order`.`config_version`, `ods`.`ods_bs_order`.`external_id`, `ods`.`ods_bs_order`.`utm_source`, `ods`.`ods_bs_order`.`match_source`, `ods`.`ods_bs_order`.`order_type`, `ods`.`ods_bs_order`.`campaign_id`, `ods`.`ods_bs_order`.`ad_match_id`, `ods`.`ods_bs_order`.`short_play_id`, `ods`.`ods_bs_order`.`episode`, `ods`.`ods_bs_order`.`del_flag`, `ods`.`ods_bs_order`.`real_dollar_net`, `ods`.`ods_bs_order`.`fee_rate`, `ods`.`ods_bs_order`.`language_code`, `ods`.`ods_bs_order`.`coupon_id`, `ods`.`ods_bs_order`.`campaign_id_v5`, `ods`.`ods_bs_order`.`ad_match_id_v5`, `ods`.`ods_bs_order`.`strategy_id`, `ods`.`ods_bs_order`.`activity_id`, `ods`.`ods_bs_order`.`country_code`, `ods`.`ods_bs_order`.`product_id`, `ods`.`ods_bs_order`.`sku1_id`
FROM `ods`.`ods_bs_order`
WHERE (date(hours_add(`ods`.`ods_bs_order`.`pay_time`, 8))) >= '2026-01-01';

-- ── dwd.dwd_bs_subscription_user_line_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_bs_subscription_user_line_view`
(
  `id` COMMENT "订阅主键，与积分流水 business_field 对齐",
  `user_id` COMMENT "用户ID",
  `sub_real_dollar` COMMENT "实付美元(ODS real_dollar，对齐验证SQL)",
  `sub_dollar` COMMENT "支付美元(ODS dollar)",
  `sub_status` COMMENT "订阅状态",
  `update_time` COMMENT "更新时间(UTC+8)"
) AS
SELECT `t`.`id`, `t`.`user_id`, `t`.`sub_real_dollar`, `t`.`sub_dollar`, `t`.`sub_status`, `t`.`update_time`
FROM (SELECT `ods`.`s`.`id`, `ods`.`s`.`user_id`, `ods`.`s`.`real_dollar` AS `sub_real_dollar`, `ods`.`s`.`dollar` AS `sub_dollar`, `ods`.`s`.`status` AS `sub_status`, hours_add(`ods`.`s`.`update_time`, 8) AS `update_time`, row_number() OVER (PARTITION BY `ods`.`s`.`id` ORDER BY hours_add(`ods`.`s`.`update_time`, 8) DESC ) AS `rn`
FROM `ods`.`ods_bs_subscription_user` AS `s`
WHERE ((ifnull(`ods`.`s`.`del_flag`, 0)) = 0) AND (`ods`.`s`.`status` IN (1, 2, 5))) `t`
WHERE `t`.`rn` = 1;

-- ── dwd.dwd_csum_bs_drama_unlock_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_csum_bs_drama_unlock_view`
(
  `id` COMMENT "主键ID",
  `dt` COMMENT "分区",
  `drama_id` COMMENT "剧集id",
  `user_id` COMMENT "用户id",
  `unlock_method` COMMENT "1.看广告2金币",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "解锁时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `short_play_id` COMMENT "短剧id",
  `episode_num` COMMENT "第几集",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_bs_drama_unlock`.`id`, `ods`.`ods_bs_drama_unlock`.`dt`, `ods`.`ods_bs_drama_unlock`.`drama_id`, `ods`.`ods_bs_drama_unlock`.`user_id`, `ods`.`ods_bs_drama_unlock`.`unlock_method`, `ods`.`ods_bs_drama_unlock`.`create_by`, hours_add(`ods`.`ods_bs_drama_unlock`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_drama_unlock`.`update_by`, hours_add(`ods`.`ods_bs_drama_unlock`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_drama_unlock`.`remark`, `ods`.`ods_bs_drama_unlock`.`short_play_id`, `ods`.`ods_bs_drama_unlock`.`episode_num`, `ods`.`ods_bs_drama_unlock`.`del_flag`
FROM `ods`.`ods_bs_drama_unlock`;

-- ── dwd.dwd_flow_app_audiences_event_view ──────────────────────────────────────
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

-- ── dwd.dwd_flow_app_event_all_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_flow_app_event_all_view`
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

-- ── dwd.dwd_flow_app_event_all_view_new ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_flow_app_event_all_view_new`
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
  `os_language` COMMENT "os_language"
) AS
SELECT `src`.`src_app_event_all`.`day` AS `dt`, mod(`src`.`src_app_event_all`.`hour` + 8, 24) AS `hour`, `src`.`src_app_event_all`.`event_id`, `src`.`src_app_event_all`.`event_name`, `src`.`src_app_event_all`.`event_extra`, hours_add(`src`.`src_app_event_all`.`event_time`, 8) AS `hours_add(event_time, 8)`, `src`.`src_app_event_all`.`uid` AS `user_id`, CASE (lower(`src`.`src_app_event_all`.`system_name`)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 WHEN 'androidTv' THEN 6 ELSE 0 END AS `platform`, `src`.`src_app_event_all`.`language` AS `sys_language`, `src`.`src_app_event_all`.`os_version`, `src`.`src_app_event_all`.`device_id`, `src`.`src_app_event_all`.`app_version`, `src`.`src_app_event_all`.`app_language`, `src`.`src_app_event_all`.`ip_address`, `src`.`src_app_event_all`.`country_code`, `src`.`src_app_event_all`.`model`, hours_add(`src`.`src_app_event_all`.`server_time`, 8) AS `hours_add(server_time, 8)`, hours_add(`src`.`src_app_event_all`.`localtime`, 8) AS `hours_add(localtime, 8)`, hours_add(`src`.`src_app_event_all`.`checktime`, 8) AS `hours_add(checktime, 8)`, `src`.`src_app_event_all`.`session_id`, `src`.`src_app_event_all`.`os`, `src`.`src_app_event_all`.`device_model`, `src`.`src_app_event_all`.`os_language`
FROM `src`.`src_app_event_all`
WHERE `src`.`src_app_event_all`.`day` < '2025-10-14' UNION ALL SELECT `src`.`src_app_event_all_1h`.`day` AS `dt`, mod(`src`.`src_app_event_all_1h`.`hour` + 8, 24) AS `hour`, `src`.`src_app_event_all_1h`.`event_id`, `src`.`src_app_event_all_1h`.`event_name`, `src`.`src_app_event_all_1h`.`event_extra`, hours_add(`src`.`src_app_event_all_1h`.`event_time`, 8) AS `hours_add(event_time, 8)`, `src`.`src_app_event_all_1h`.`uid` AS `user_id`, CASE (lower(`src`.`src_app_event_all_1h`.`system_name`)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 WHEN 'androidTv' THEN 6 ELSE 0 END AS `platform`, `src`.`src_app_event_all_1h`.`language` AS `sys_language`, `src`.`src_app_event_all_1h`.`os_version`, `src`.`src_app_event_all_1h`.`device_id`, `src`.`src_app_event_all_1h`.`app_version`, `src`.`src_app_event_all_1h`.`app_language`, `src`.`src_app_event_all_1h`.`ip_address`, `src`.`src_app_event_all_1h`.`country_code`, `src`.`src_app_event_all_1h`.`model`, hours_add(`src`.`src_app_event_all_1h`.`server_time`, 8) AS `hours_add(server_time, 8)`, hours_add(`src`.`src_app_event_all_1h`.`localtime`, 8) AS `hours_add(localtime, 8)`, hours_add(`src`.`src_app_event_all_1h`.`checktime`, 8) AS `hours_add(checktime, 8)`, `src`.`src_app_event_all_1h`.`session_id`, `src`.`src_app_event_all_1h`.`os`, `src`.`src_app_event_all_1h`.`device_model`, `src`.`src_app_event_all_1h`.`os_language`
FROM `src`.`src_app_event_all_1h`
WHERE `src`.`src_app_event_all_1h`.`day` >= '2025-10-14';

-- ── dwd.dwd_flow_app_event_all_view_tmp ──────────────────────────────────────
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

-- ── dwd.dwd_flow_bs_event_record_view ──────────────────────────────────────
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

-- ── dwd.dwd_flow_server_event_view ──────────────────────────────────────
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

-- ── dwd.dwd_flow_short_link_url_click_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_flow_short_link_url_click_view`
(
  `dt` COMMENT "日期，分区字段",
  `id` COMMENT "id",
  `ip` COMMENT "ip",
  `link_id` COMMENT "链接id",
  `link_type` COMMENT "链接类型",
  `platform` COMMENT "平台 1-安卓 2-ios",
  `request_time` COMMENT "请求时间",
  `short_link_url` COMMENT "请求url",
  `ua` COMMENT "请求头"
) AS
SELECT `src`.`src_short_link_url_click`.`dt`, `src`.`src_short_link_url_click`.`id`, `src`.`src_short_link_url_click`.`ip`, `src`.`src_short_link_url_click`.`link_id`, `src`.`src_short_link_url_click`.`link_type`, `src`.`src_short_link_url_click`.`platform`, hours_add(`src`.`src_short_link_url_click`.`request_time`, 8) AS `request_time`, `src`.`src_short_link_url_click`.`short_link_url`, `src`.`src_short_link_url_click`.`ua`
FROM `src`.`src_short_link_url_click`;

-- ── dwd.dwd_grant_bs_bonus_record_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_grant_bs_bonus_record_view`
(
  `id` COMMENT "主键ID",
  `bonus` COMMENT "bonus 数",
  `source` COMMENT "金币来源 1 看广告 2签到 3充值 4.看剧减少金币",
  `is_add` COMMENT "1 增加金币 2减少金币",
  `expiry_time` COMMENT "过期时间",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志： 0否1是",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `user_id` COMMENT "用户id",
  `gold_type` COMMENT "金币类型1coins 2boins",
  `expiry_handle` COMMENT "0:未处理过期1 已处理过期",
  `version` COMMENT "版本号",
  `delta_value` COMMENT "过期时,应扣减账户值",
  `be_cost` COMMENT "支出数额",
  `business_id` COMMENT "业务id",
  `order_no` COMMENT "支付订单号",
  `language_code` COMMENT "语言",
  `country_code` COMMENT "国家地区编码"
) AS
SELECT `ods`.`ods_bs_bonus_record`.`id`, `ods`.`ods_bs_bonus_record`.`bonus`, `ods`.`ods_bs_bonus_record`.`source`, `ods`.`ods_bs_bonus_record`.`is_add`, hours_add(`ods`.`ods_bs_bonus_record`.`expiry_time`, 8) AS `expiry_time`, `ods`.`ods_bs_bonus_record`.`create_by`, hours_add(`ods`.`ods_bs_bonus_record`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_bonus_record`.`update_by`, `ods`.`ods_bs_bonus_record`.`del_flag`, hours_add(`ods`.`ods_bs_bonus_record`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_bonus_record`.`remark`, `ods`.`ods_bs_bonus_record`.`user_id`, `ods`.`ods_bs_bonus_record`.`gold_type`, `ods`.`ods_bs_bonus_record`.`expiry_handle`, hours_add(`ods`.`ods_bs_bonus_record`.`version`, 8) AS `version`, `ods`.`ods_bs_bonus_record`.`delta_value`, `ods`.`ods_bs_bonus_record`.`be_cost`, `ods`.`ods_bs_bonus_record`.`business_id`, `ods`.`ods_bs_bonus_record`.`order_no`, `ods`.`ods_bs_bonus_record`.`language_code`, `ods`.`ods_bs_bonus_record`.`country_code`
FROM `ods`.`ods_bs_bonus_record`;

-- ── dwd.dwd_tiktok_iaa_hour_campaign_report_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_tiktok_iaa_hour_campaign_report_view`
(
  `dt` COMMENT "stat_time_day 日期字段",
  `hour` COMMENT "小时",
  `stat_time_day` COMMENT "原始投放日期",
  `id` COMMENT "主键ID",
  `account_id` COMMENT "广告主账号ID",
  `account_name` COMMENT "广告主账号名称",
  `country_code` COMMENT "投放国家",
  `campaign_id` COMMENT "推广系列Id",
  `campaign_name` COMMENT "推广系列名称",
  `campaign_budget` COMMENT "推广系列预算",
  `spend` COMMENT "总消耗",
  `cpc` COMMENT "每次点击平均花费金额",
  `cpm` COMMENT "cpm",
  `impressions` COMMENT "展示数",
  `gross_impressions` COMMENT "总展示数（包括无效展示）",
  `clicks` COMMENT "点击量",
  `ctr` COMMENT "点击量/展示次数",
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
  `ad_income_day0` COMMENT "Day0广告收入",
  `ad_income_day6` COMMENT "Day6广告收入",
  `ad_income_day13` COMMENT "Day13广告收入",
  `create_time` COMMENT "创建时间utc8",
  `update_time` COMMENT "更新时间utc8"
) AS
SELECT `ods`.`ods_tiktok_iaa_hour_campaign_report`.`dt`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`hour`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`stat_time_day`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`id`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`account_id`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`account_name`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`country_code`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`campaign_id`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`campaign_name`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`campaign_budget`, CAST(`ods`.`ods_tiktok_iaa_hour_campaign_report`.`spend` AS DOUBLE) AS `spend`, CAST(`ods`.`ods_tiktok_iaa_hour_campaign_report`.`cpc` AS DOUBLE) AS `cpc`, CAST(`ods`.`ods_tiktok_iaa_hour_campaign_report`.`cpm` AS DOUBLE) AS `cpm`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`impressions`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`gross_impressions`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`clicks`, CAST(`ods`.`ods_tiktok_iaa_hour_campaign_report`.`ctr` AS DOUBLE) AS `ctr`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`reach`, CAST(`ods`.`ods_tiktok_iaa_hour_campaign_report`.`cost_per_1000_reached` AS DOUBLE) AS `cost_per_1000_reached`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`currency`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`video_play_actions`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`video_watched_2s`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`video_watched_6s`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`average_video_play`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`average_video_play_per_user`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`video_views_p25`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`video_views_p50`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`video_views_p75`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`video_views_p100`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`engaged_view`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`engaged_view_15s`, CAST(`ods`.`ods_tiktok_iaa_hour_campaign_report`.`ad_income_day0` AS DOUBLE) AS `ad_income_day0`, CAST(`ods`.`ods_tiktok_iaa_hour_campaign_report`.`ad_income_day6` AS DOUBLE) AS `ad_income_day6`, CAST(`ods`.`ods_tiktok_iaa_hour_campaign_report`.`ad_income_day13` AS DOUBLE) AS `ad_income_day13`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`create_time`, `ods`.`ods_tiktok_iaa_hour_campaign_report`.`update_time`
FROM `ods`.`ods_tiktok_iaa_hour_campaign_report`;

-- ── dwd.dwd_trade_bs_order_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_trade_bs_order_view`
(
  `dt` COMMENT "充值日期-pay_time字段",
  `id` COMMENT "自增id",
  `sku_id` COMMENT "商品id",
  `pay_amount` COMMENT "支付金额",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `user_id` COMMENT "用户id",
  `order_no` COMMENT "订单号",
  `pay_time` COMMENT "支付时间",
  `order_status` COMMENT "1.待支付2已支付",
  `sku_type` COMMENT "商品类型1.首冲消失2不消失",
  `platform` COMMENT "1 安卓2ios",
  `coins` COMMENT "充值获得的金币",
  `give_coins` COMMENT "赠送coins",
  `report` COMMENT "是否已上报1是2否",
  `naturally_install` COMMENT "是否自然安装1是2否",
  `currency` COMMENT "货币代码",
  `quantity` COMMENT "数量",
  `pay_token` COMMENT "支付token",
  `signature` COMMENT "支付签名",
  `dollar` COMMENT "美元",
  `is_retain` COMMENT "支付的是否是膨胀sku商品",
  `given_coin_type` COMMENT "赠送coin类型 1coin 2bonus",
  `app_version` COMMENT "客户端版本号",
  `config_version` COMMENT "pixe版本号",
  `external_id` COMMENT "external_id",
  `utm_source` COMMENT "上报渠道",
  `match_source` COMMENT "1.落地页上报2.应用上报",
  `order_type` COMMENT "orderType，3-adyen订单；4-paypal订单",
  `campaign_id` COMMENT "campaign_id",
  `ad_match_id` COMMENT "归因id",
  `short_play_id` COMMENT "充值剧id",
  `short_play_code` COMMENT "充值剧code",
  `episode` COMMENT "剧集集数",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `real_dollar_net` COMMENT "扣除通道费后的充值金额",
  `fee_rate` COMMENT "扣去通道费费后的比例",
  `app_language` COMMENT "语言",
  `coupon_id` COMMENT "传入后台券的id",
  `campaign_id_v5` COMMENT "V5报表的campaign_id",
  `ad_match_id_v5` COMMENT "归因idV5",
  `strategy_id` COMMENT "策略ID",
  `activity_id` COMMENT "活动ID",
  `country_code` COMMENT "支付ip国家",
  `product_id` COMMENT "商品ID",
  `sku1_id` COMMENT "商品sku"
) AS
SELECT date(hours_add(`ods`.`a`.`pay_time`, 8)) AS `dt`, `ods`.`a`.`id`, `ods`.`a`.`sku_id`, `ods`.`a`.`pay_amount`, `ods`.`a`.`create_by`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, `ods`.`a`.`update_by`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`remark`, `ods`.`a`.`user_id`, `ods`.`a`.`order_no`, hours_add(`ods`.`a`.`pay_time`, 8) AS `pay_time`, `ods`.`a`.`order_status`, `ods`.`a`.`sku_type`, `ods`.`a`.`platform`, `ods`.`a`.`coins`, `ods`.`a`.`give_coins`, `ods`.`a`.`report`, `ods`.`a`.`naturally_install`, `ods`.`a`.`currency`, `ods`.`a`.`quantity`, `ods`.`a`.`pay_token`, `ods`.`a`.`signature`, `ods`.`a`.`dollar`, `ods`.`a`.`is_retain`, `ods`.`a`.`given_coin_type`, `ods`.`a`.`client_version`, `ods`.`a`.`config_version`, `ods`.`a`.`external_id`, `ods`.`a`.`utm_source`, `ods`.`a`.`match_source`, `ods`.`a`.`order_type`, `ods`.`a`.`campaign_id`, `ods`.`a`.`ad_match_id`, coalesce(`dim`.`b`.`short_play_id`, `dim`.`c`.`short_play_id`, `ods`.`a`.`short_play_id`) AS `short_play_id`, coalesce(`dim`.`b`.`short_play_code`, `dim`.`c`.`short_play_code`) AS `short_play_code`, `ods`.`a`.`episode`, `ods`.`a`.`del_flag`, if(`ods`.`a`.`order_status` IN (4, 5), -1 * (abs(`ods`.`a`.`real_dollar_net`)), `ods`.`a`.`real_dollar_net`) AS `real_dollar_net`, `ods`.`a`.`fee_rate`, replace(lower(`ods`.`a`.`language_code`), 'zh-', 'zh_') AS `app_language`, `ods`.`a`.`coupon_id`, `ods`.`a`.`campaign_id_v5`, `ods`.`a`.`ad_match_id_v5`, `ods`.`a`.`strategy_id`, `ods`.`a`.`activity_id`, `ods`.`a`.`country_code`, `ods`.`a`.`product_id`, `ods`.`a`.`sku1_id`
FROM `ods`.`ods_bs_order` AS `a` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `b` ON `ods`.`a`.`short_play_id` = `dim`.`b`.`short_play_id` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `c` ON `ods`.`a`.`short_play_id` = `dim`.`c`.`short_play_code`
WHERE `ods`.`a`.`is_test` = 2;

-- ── dwd.dwd_trade_subscription_user_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_trade_subscription_user_view`
(
  `dt` COMMENT "订阅日期-create_time字段",
  `id` COMMENT "主键",
  `user_id` COMMENT "用户id",
  `sku_id` COMMENT "平台订阅id",
  `product_id` COMMENT "订阅国家配置id",
  `platform` COMMENT "平台 1 android ； 2 ios",
  `country_code` COMMENT "国家编码",
  `source` COMMENT "订阅场景",
  `device_id` COMMENT "设备id",
  `pay_amount` COMMENT "支付金额,单位分",
  `currency_code` COMMENT "货币类型",
  `dollar` COMMENT "支付换算成 美元",
  `order_no` COMMENT "订单号",
  `pay_token` COMMENT "支付token",
  `is_test` COMMENT "是否是测试",
  `pay_time` COMMENT "支付时间",
  `start_time` COMMENT "开始时间",
  `end_time` COMMENT "结束时间",
  `end_time_real` COMMENT "实时结束时间",
  `status` COMMENT "订阅状态 0 未确认 1 正常 2 已退款 3 续费失败",
  `first_subscription` COMMENT "是否首次订阅",
  `first_subscription_order_no` COMMENT "首次订阅的订单no，cms后台统计续订次数使用",
  `subscription_right` COMMENT "订阅权益，订阅时从订阅商品中复制过来",
  `receive_coins` COMMENT "首次奖励的coins",
  `receive_bonus` COMMENT "已收到的奖励数量",
  `last_receive_day` COMMENT "最后一次领取奖励的天数",
  `receive_type` COMMENT "奖励领取类型： 1 每次领取当日奖励； 2 每次领取当日和之前未领取日期的奖励",
  `app_version` COMMENT "支付的客户端版本号",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `create_by` COMMENT "创建者",
  `update_by` COMMENT "更新者",
  `renewal_count` COMMENT "续订次数",
  `refund_count` COMMENT "退款次数",
  `origin_user_id` COMMENT "账号合并原始用户id",
  `config_version` COMMENT "pixe版本号",
  `external_id` COMMENT "external_id",
  `report` COMMENT "是否已上报1是2否",
  `match_source` COMMENT "1.落地页上报2.应用上报",
  `utm_source` COMMENT "上报渠道",
  `naturally_install` COMMENT "是否自然安装1是2否",
  `introductory_amount` COMMENT "折扣金额,单位分",
  `real_amount` COMMENT "实际金额,单位分",
  `real_dollar` COMMENT "实际美元金额",
  `new_subscribe_test` COMMENT "新订阅数据标识，为了兼容改变bonus下发",
  `campaign_id` COMMENT "campaign_id",
  `ad_match_id` COMMENT "归因id",
  `short_play_id` COMMENT "充值剧id",
  `short_play_code` COMMENT "充值剧code",
  `episode` COMMENT "剧集集数",
  `real_dollar_net` COMMENT "扣除渠道费的净收入",
  `obfuscated_external_account_id` COMMENT "安卓订阅是上传的账号id",
  `new_product_id` COMMENT "降级时的新商品id",
  `prev_pay_amount` COMMENT "降级操作时上个订阅的支付金额，单位分",
  `marketing_campaign_id` COMMENT "关联的常规营销活动",
  `linked_pay_token` COMMENT "升降级时关联的token",
  `next_sku_id` COMMENT "下一笔续订sku_id",
  `activity_id` COMMENT "活动id或常规营销活动id",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `fee_rate` COMMENT "费率",
  `app_language` COMMENT "语言",
  `coupon_id` COMMENT "券ID",
  `campaign_id_v5` COMMENT "V5报表的campaign_id",
  `ad_match_id_v5` COMMENT "归因idV5",
  `strategy_id` COMMENT "策略id",
  `subscription_id` COMMENT "订阅config表id",
  `is_retain` COMMENT "是否挽留商品- 0：否；1：是",
  `offer_id` COMMENT "优惠ID",
  `order_type` COMMENT "订单来源",
  `stripe_subscription` COMMENT "stripe的订阅id",
  `is_restore` COMMENT "是否是补单 1是，0否",
  `resource_id` COMMENT "资源位id",
  `audience_id` COMMENT "受众id",
  `scene_type` COMMENT "场景类型"
) AS
SELECT date(hours_add(`ods`.`a`.`create_time`, 8)) AS `date(hours_add(ods.ods_bs_subscription_user.create_time, 8))`, `ods`.`a`.`id`, `ods`.`a`.`user_id`, `ods`.`a`.`sku_id`, `ods`.`a`.`product_id`, `ods`.`a`.`platform`, `ods`.`a`.`country_code`, `ods`.`a`.`source`, `ods`.`a`.`device_id`, `ods`.`a`.`pay_amount`, `ods`.`a`.`currency_code`, `ods`.`a`.`dollar`, `ods`.`a`.`order_no`, `ods`.`a`.`pay_token`, `ods`.`a`.`is_test`, hours_add(`ods`.`a`.`pay_time`, 8) AS `pay_time`, from_unixtime(substr(`ods`.`a`.`start_time`, 1, 10)) AS `start_time`, from_unixtime(substr(`ods`.`a`.`end_time`, 1, 10)) AS `end_time`, from_unixtime(substr(`ods`.`a`.`end_time_real`, 1, 10)) AS `end_time_real`, `ods`.`a`.`status`, `ods`.`a`.`first_subscription`, `ods`.`a`.`first_subscription_order_no`, `ods`.`a`.`subscription_right`, `ods`.`a`.`receive_coins`, `ods`.`a`.`receive_bonus`, `ods`.`a`.`last_receive_day`, `ods`.`a`.`receive_type`, `ods`.`a`.`client_version` AS `app_version`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`create_by`, `ods`.`a`.`update_by`, `ods`.`a`.`renewal_count`, `ods`.`a`.`refund_count`, `ods`.`a`.`origin_user_id`, `ods`.`a`.`config_version`, `ods`.`a`.`external_id`, `ods`.`a`.`report`, `ods`.`a`.`match_source`, `ods`.`a`.`utm_source`, `ods`.`a`.`naturally_install`, `ods`.`a`.`introductory_amount`, `ods`.`a`.`real_amount`, `ods`.`a`.`real_dollar`, `ods`.`a`.`new_subscribe_test`, `ods`.`a`.`campaign_id`, `ods`.`a`.`ad_match_id`, `ods`.`a`.`short_play_id`, coalesce(`dim`.`b`.`short_play_code`, `dim`.`c`.`short_play_code`) AS `short_play_code`, `ods`.`a`.`episode`, `ods`.`a`.`real_dollar_net`, `ods`.`a`.`obfuscated_external_account_id`, `ods`.`a`.`new_product_id`, `ods`.`a`.`prev_pay_amount`, `ods`.`a`.`marketing_campaign_id`, `ods`.`a`.`linked_pay_token`, `ods`.`a`.`next_sku_id`, `ods`.`a`.`activity_id`, `ods`.`a`.`del_flag`, `ods`.`a`.`fee_rate`, replace(lower(`ods`.`a`.`language_code`), 'zh-', 'zh_') AS `app_language`, `ods`.`a`.`coupon_id`, `ods`.`a`.`campaign_id_v5`, `ods`.`a`.`ad_match_id_v5`, `ods`.`a`.`strategy_id`, `ods`.`a`.`subscription_id`, `ods`.`a`.`is_retain`, `ods`.`a`.`offer_id`, `ods`.`a`.`order_type`, `ods`.`a`.`stripe_subscription`, `ods`.`a`.`is_restore`, `ods`.`a`.`resource_id`, `ods`.`a`.`audience_id`, `ods`.`a`.`scene_type`
FROM `ods`.`ods_bs_subscription_user` AS `a` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `b` ON `ods`.`a`.`short_play_id` = `dim`.`b`.`short_play_id` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `c` ON `ods`.`a`.`short_play_id` = `dim`.`c`.`short_play_code`
WHERE `ods`.`a`.`is_test` = 2;

-- ── dwd.dwd_trade_subscription_user_view_bak ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_trade_subscription_user_view_bak`
(
  `dt` COMMENT "订阅日期-create_time字段",
  `id` COMMENT "主键",
  `user_id` COMMENT "用户id",
  `sku_id` COMMENT "平台订阅id",
  `product_id` COMMENT "订阅国家配置id",
  `platform` COMMENT "平台 1 android ； 2 ios",
  `country_code` COMMENT "国家编码",
  `source` COMMENT "订阅场景",
  `device_id` COMMENT "设备id",
  `pay_amount` COMMENT "支付金额,单位分",
  `currency_code` COMMENT "货币类型",
  `dollar` COMMENT "支付换算成 美元",
  `order_no` COMMENT "订单号",
  `pay_token` COMMENT "支付token",
  `is_test` COMMENT "是否是测试",
  `pay_time` COMMENT "支付时间",
  `start_time` COMMENT "开始时间",
  `end_time` COMMENT "结束时间",
  `end_time_real` COMMENT "实时结束时间",
  `status` COMMENT "订阅状态 0 未确认 1 正常 2 已退款 3 续费失败",
  `first_subscription` COMMENT "是否首次订阅",
  `first_subscription_order_no` COMMENT "首次订阅的订单no，cms后台统计续订次数使用",
  `subscription_right` COMMENT "订阅权益，订阅时从订阅商品中复制过来",
  `receive_coins` COMMENT "首次奖励的coins",
  `receive_bonus` COMMENT "已收到的奖励数量",
  `last_receive_day` COMMENT "最后一次领取奖励的天数",
  `receive_type` COMMENT "奖励领取类型： 1 每次领取当日奖励； 2 每次领取当日和之前未领取日期的奖励",
  `app_version` COMMENT "支付的客户端版本号",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `create_by` COMMENT "创建者",
  `update_by` COMMENT "更新者",
  `renewal_count` COMMENT "续订次数",
  `refund_count` COMMENT "退款次数",
  `origin_user_id` COMMENT "账号合并原始用户id",
  `config_version` COMMENT "pixe版本号",
  `external_id` COMMENT "external_id",
  `report` COMMENT "是否已上报1是2否",
  `match_source` COMMENT "1.落地页上报2.应用上报",
  `utm_source` COMMENT "上报渠道",
  `naturally_install` COMMENT "是否自然安装1是2否",
  `introductory_amount` COMMENT "折扣金额,单位分",
  `real_amount` COMMENT "实际金额,单位分",
  `real_dollar` COMMENT "实际美元金额",
  `new_subscribe_test` COMMENT "新订阅数据标识，为了兼容改变bonus下发",
  `campaign_id` COMMENT "campaign_id",
  `ad_match_id` COMMENT "归因id",
  `short_play_id` COMMENT "充值剧id",
  `short_play_code` COMMENT "充值剧code",
  `episode` COMMENT "剧集集数",
  `real_dollar_net` COMMENT "扣除渠道费的净收入",
  `obfuscated_external_account_id` COMMENT "安卓订阅是上传的账号id",
  `new_product_id` COMMENT "降级时的新商品id",
  `prev_pay_amount` COMMENT "降级操作时上个订阅的支付金额，单位分",
  `marketing_campaign_id` COMMENT "关联的常规营销活动",
  `linked_pay_token` COMMENT "升降级时关联的token",
  `next_sku_id` COMMENT "下一笔续订sku_id",
  `activity_id` COMMENT "活动id或常规营销活动id",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `fee_rate` COMMENT "费率",
  `app_language` COMMENT "语言",
  `coupon_id` COMMENT "券ID",
  `campaign_id_v5` COMMENT "V5报表的campaign_id",
  `ad_match_id_v5` COMMENT "归因idV5",
  `strategy_id` COMMENT "策略id",
  `subscription_id` COMMENT "订阅config表id",
  `is_retain` COMMENT "是否挽留商品- 0：否；1：是",
  `offer_id` COMMENT "优惠ID",
  `order_type` COMMENT "订单来源"
) AS
SELECT date(hours_add(`ods`.`a`.`create_time`, 8)) AS `date(hours_add(ods.ods_bs_subscription_user.create_time, 8))`, `ods`.`a`.`id`, `ods`.`a`.`user_id`, `ods`.`a`.`sku_id`, `ods`.`a`.`product_id`, `ods`.`a`.`platform`, `ods`.`a`.`country_code`, `ods`.`a`.`source`, `ods`.`a`.`device_id`, `ods`.`a`.`pay_amount`, `ods`.`a`.`currency_code`, `ods`.`a`.`dollar`, `ods`.`a`.`order_no`, `ods`.`a`.`pay_token`, `ods`.`a`.`is_test`, hours_add(`ods`.`a`.`pay_time`, 8) AS `pay_time`, from_unixtime(substr(`ods`.`a`.`start_time`, 1, 10)) AS `start_time`, from_unixtime(substr(`ods`.`a`.`end_time`, 1, 10)) AS `end_time`, from_unixtime(substr(`ods`.`a`.`end_time_real`, 1, 10)) AS `end_time_real`, `ods`.`a`.`status`, `ods`.`a`.`first_subscription`, `ods`.`a`.`first_subscription_order_no`, `ods`.`a`.`subscription_right`, `ods`.`a`.`receive_coins`, `ods`.`a`.`receive_bonus`, `ods`.`a`.`last_receive_day`, `ods`.`a`.`receive_type`, `ods`.`a`.`client_version` AS `app_version`, hours_add(`ods`.`a`.`create_time`, 8) AS `create_time`, hours_add(`ods`.`a`.`update_time`, 8) AS `update_time`, `ods`.`a`.`create_by`, `ods`.`a`.`update_by`, `ods`.`a`.`renewal_count`, `ods`.`a`.`refund_count`, `ods`.`a`.`origin_user_id`, `ods`.`a`.`config_version`, `ods`.`a`.`external_id`, `ods`.`a`.`report`, `ods`.`a`.`match_source`, `ods`.`a`.`utm_source`, `ods`.`a`.`naturally_install`, `ods`.`a`.`introductory_amount`, `ods`.`a`.`real_amount`, `ods`.`a`.`real_dollar`, `ods`.`a`.`new_subscribe_test`, `ods`.`a`.`campaign_id`, `ods`.`a`.`ad_match_id`, `ods`.`a`.`short_play_id`, coalesce(`dim`.`b`.`short_play_code`, `dim`.`c`.`short_play_code`) AS `short_play_code`, `ods`.`a`.`episode`, `ods`.`a`.`real_dollar_net`, `ods`.`a`.`obfuscated_external_account_id`, `ods`.`a`.`new_product_id`, `ods`.`a`.`prev_pay_amount`, `ods`.`a`.`marketing_campaign_id`, `ods`.`a`.`linked_pay_token`, `ods`.`a`.`next_sku_id`, `ods`.`a`.`activity_id`, `ods`.`a`.`del_flag`, `ods`.`a`.`fee_rate`, replace(lower(`ods`.`a`.`language_code`), 'zh-', 'zh_') AS `app_language`, `ods`.`a`.`coupon_id`, `ods`.`a`.`campaign_id_v5`, `ods`.`a`.`ad_match_id_v5`, `ods`.`a`.`strategy_id`, `ods`.`a`.`subscription_id`, `ods`.`a`.`is_retain`, `ods`.`a`.`offer_id`, `ods`.`a`.`order_type`
FROM `ods`.`ods_bs_subscription_user` AS `a` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `b` ON `ods`.`a`.`short_play_id` = `dim`.`b`.`short_play_id` LEFT OUTER JOIN `dim`.`dim_short_play_id_info` AS `c` ON `ods`.`a`.`short_play_id` = `dim`.`c`.`short_play_code`
WHERE `ods`.`a`.`is_test` = 2;

-- ── dwd.dwd_trade_third_pay_order_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_trade_third_pay_order_view`
(
  `id` COMMENT "id",
  `product_id` COMMENT "商品id",
  `product_config_id` COMMENT "商品配置id",
  `product_channel_config_id` COMMENT "商品配置渠道id",
  `pay_amount` COMMENT "支付金额，本币，分",
  `create_by` COMMENT "创建者",
  `create_time` COMMENT "创建时间",
  `update_by` COMMENT "更新者",
  `update_time` COMMENT "更新时间",
  `remark` COMMENT "备注",
  `user_id` COMMENT "用户id",
  `order_no` COMMENT "订单号",
  `order_type` COMMENT "1：adyen；2-paypal",
  `payment_type` COMMENT "支付方式",
  `card_bin` COMMENT "卡bin",
  `card_summary` COMMENT "卡summary",
  `pay_time` COMMENT "支付时间",
  `pay_time_stamp` COMMENT "支付时间戳",
  `order_status` COMMENT "1.待支付；2已支付；3已发放商品；-1已取消",
  `sku_type` COMMENT "商品类型1.首冲消失2不消失",
  `platform` COMMENT "1 安卓2ios",
  `coins` COMMENT "充值",
  `give_coins` COMMENT "赠送coins",
  `is_test` COMMENT "1是2否",
  `currency` COMMENT "货币代码",
  `quantity` COMMENT "数量",
  `dollar` COMMENT "美元",
  `is_retain` COMMENT "支付的是否是膨胀sku商品",
  `given_coin_type` COMMENT "赠送coin类型 1coin 2bonus",
  `client_version` COMMENT "客户端版本号",
  `create_order_request` COMMENT "创建订单请求body",
  `create_order_response` COMMENT "创建订单响应",
  `create_order_detail` COMMENT "创建订单detail Response",
  `paypal_order_no` COMMENT "paypal订单号",
  `short_play_id` COMMENT "充值剧id",
  `episode` COMMENT "剧集集数",
  `trace_id` COMMENT "traceId",
  `order_version` COMMENT "订单版本",
  `order_country_code` COMMENT "创建订单时的国家",
  `stripe_session_id` COMMENT "stripe订单id",
  `stripe_payment_intent_id` COMMENT "stripe支付id",
  `paypal_capture_id` COMMENT "paypal支付id",
  `second_address` COMMENT "二级地址",
  `air_wallex_id` COMMENT "空中云汇返回的id",
  `real_dollar_net` COMMENT "扣除通道费的净收入",
  `fee_rate` COMMENT "扣去通道费后的比例",
  `language_code` COMMENT "用户支付订单时的语言",
  `start_time` COMMENT "订阅开始时间",
  `end_time` COMMENT "订阅结束时间",
  `order_kind` COMMENT "订单类型，0-内购，1-订阅",
  `is_cancel` COMMENT "是否取消续订",
  `is_last` COMMENT "订阅是否用户最后一笔",
  `renew_deal_status` COMMENT "续订处理状态 0-待处理 1-处理成功 2-处理异常",
  `renew_deal_time` COMMENT "续订最后处理时间",
  `fail_reason` COMMENT "失败原因",
  `dispute_status` COMMENT "争议状态 1-争议中 2-已拒付(客户胜诉) 3-商户胜诉 4-争议撤销",
  `fraud_status` COMMENT "欺诈状态 1-是欺诈",
  `dispute_time` COMMENT "争议时间",
  `fraud_time` COMMENT "欺诈时间"
) AS
SELECT `ods`.`ods_bs_third_pay_order`.`id`, `ods`.`ods_bs_third_pay_order`.`product_id`, `ods`.`ods_bs_third_pay_order`.`product_config_id`, `ods`.`ods_bs_third_pay_order`.`product_channel_config_id`, `ods`.`ods_bs_third_pay_order`.`pay_amount`, `ods`.`ods_bs_third_pay_order`.`create_by`, hours_add(`ods`.`ods_bs_third_pay_order`.`create_time`, 8) AS `create_time`, `ods`.`ods_bs_third_pay_order`.`update_by`, hours_add(`ods`.`ods_bs_third_pay_order`.`update_time`, 8) AS `update_time`, `ods`.`ods_bs_third_pay_order`.`remark`, `ods`.`ods_bs_third_pay_order`.`user_id`, `ods`.`ods_bs_third_pay_order`.`order_no`, `ods`.`ods_bs_third_pay_order`.`order_type`, `ods`.`ods_bs_third_pay_order`.`payment_type`, `ods`.`ods_bs_third_pay_order`.`card_bin`, `ods`.`ods_bs_third_pay_order`.`card_summary`, hours_add(`ods`.`ods_bs_third_pay_order`.`pay_time`, 8) AS `pay_time`, `ods`.`ods_bs_third_pay_order`.`pay_time_stamp`, `ods`.`ods_bs_third_pay_order`.`order_status`, `ods`.`ods_bs_third_pay_order`.`sku_type`, `ods`.`ods_bs_third_pay_order`.`platform`, `ods`.`ods_bs_third_pay_order`.`coins`, `ods`.`ods_bs_third_pay_order`.`give_coins`, `ods`.`ods_bs_third_pay_order`.`is_test`, `ods`.`ods_bs_third_pay_order`.`currency`, `ods`.`ods_bs_third_pay_order`.`quantity`, `ods`.`ods_bs_third_pay_order`.`dollar`, `ods`.`ods_bs_third_pay_order`.`is_retain`, `ods`.`ods_bs_third_pay_order`.`given_coin_type`, `ods`.`ods_bs_third_pay_order`.`client_version`, `ods`.`ods_bs_third_pay_order`.`create_order_request`, `ods`.`ods_bs_third_pay_order`.`create_order_response`, `ods`.`ods_bs_third_pay_order`.`create_order_detail`, `ods`.`ods_bs_third_pay_order`.`paypal_order_no`, `ods`.`ods_bs_third_pay_order`.`short_play_id`, `ods`.`ods_bs_third_pay_order`.`episode`, `ods`.`ods_bs_third_pay_order`.`trace_id`, `ods`.`ods_bs_third_pay_order`.`order_version`, `ods`.`ods_bs_third_pay_order`.`order_country_code`, `ods`.`ods_bs_third_pay_order`.`stripe_session_id`, `ods`.`ods_bs_third_pay_order`.`stripe_payment_intent_id`, `ods`.`ods_bs_third_pay_order`.`paypal_capture_id`, `ods`.`ods_bs_third_pay_order`.`second_address`, `ods`.`ods_bs_third_pay_order`.`air_wallex_id`, `ods`.`ods_bs_third_pay_order`.`real_dollar_net`, `ods`.`ods_bs_third_pay_order`.`fee_rate`, `ods`.`ods_bs_third_pay_order`.`language_code`, `ods`.`ods_bs_third_pay_order`.`start_time`, `ods`.`ods_bs_third_pay_order`.`end_time`, `ods`.`ods_bs_third_pay_order`.`order_kind`, `ods`.`ods_bs_third_pay_order`.`is_cancel`, `ods`.`ods_bs_third_pay_order`.`is_last`, `ods`.`ods_bs_third_pay_order`.`renew_deal_status`, `ods`.`ods_bs_third_pay_order`.`renew_deal_time`, `ods`.`ods_bs_third_pay_order`.`fail_reason`, `ods`.`ods_bs_third_pay_order`.`dispute_status`, `ods`.`ods_bs_third_pay_order`.`fraud_status`, hours_add(`ods`.`ods_bs_third_pay_order`.`dispute_time`, 8) AS `dispute_time`, hours_add(`ods`.`ods_bs_third_pay_order`.`fraud_time`, 8) AS `fraud_time`
FROM `ods`.`ods_bs_third_pay_order`
WHERE `ods`.`ods_bs_third_pay_order`.`is_test` = 2;

-- ── dwd.dwd_watch_user_watch_history_view ──────────────────────────────────────
CREATE VIEW `dwd`.`dwd_watch_user_watch_history_view`
(
  `id` COMMENT "主键ID",
  `dt` COMMENT "分区",
  `watch_time` COMMENT "观看的时间数(比如观看到第几秒)",
  `user_id` COMMENT "用户id",
  `drama_id` COMMENT "剧集id",
  `last_watch_time` COMMENT "最后一次观看时间",
  `cover_id` COMMENT "短剧图片",
  `episode_num` COMMENT "第几集",
  `max_episode_num` COMMENT "观看的最大集数",
  `short_play_name` COMMENT "短剧名称",
  `total_episodes` COMMENT "总集数",
  `short_play_id` COMMENT "短剧id",
  `video_duration` COMMENT "视频时长单位s",
  `finished_reading` COMMENT "是否已看完1是2否",
  `watched_max_episode_num` COMMENT "已观看的最大集数"
) AS
SELECT `ods`.`ods_bs_watch_history`.`id`, `ods`.`ods_bs_watch_history`.`dt`, `ods`.`ods_bs_watch_history`.`watch_time`, `ods`.`ods_bs_watch_history`.`user_id`, `ods`.`ods_bs_watch_history`.`drama_id`, hours_add(`ods`.`ods_bs_watch_history`.`last_watch_time`, 8) AS `last_watch_time`, `ods`.`ods_bs_watch_history`.`cover_id`, `ods`.`ods_bs_watch_history`.`episode_num`, `ods`.`ods_bs_watch_history`.`max_episode_num`, `ods`.`ods_bs_watch_history`.`short_play_name`, `ods`.`ods_bs_watch_history`.`total_episodes`, `ods`.`ods_bs_watch_history`.`short_play_id`, `ods`.`ods_bs_watch_history`.`video_duration`, `ods`.`ods_bs_watch_history`.`finished_reading`, `ods`.`ods_bs_watch_history`.`watched_max_episode_num`
FROM `ods`.`ods_bs_watch_history`;

-- ── dwm.dwm_trade_user_order_research_view ──────────────────────────────────────
CREATE VIEW `dwm`.`dwm_trade_user_order_research_view`
(
  `dt`,
  `user_id`,
  `sku_id`,
  `sku_type`,
  `order_type`,
  `platform`,
  `order_status`,
  `app_version`,
  `app_language`,
  `campaign_id`,
  `campaign_id_v5`,
  `ad_match_id`,
  `ad_match_id_v5`,
  `short_play_id`,
  `episode`,
  `reg_tm`,
  `reg_days`,
  `reg_device_id`,
  `reg_country_code`,
  `reg_platform`,
  `fst_unlock_sp_id`,
  `country_code`,
  `sku_name`,
  `pay_cnt`,
  `pay_amt`,
  `pay_net_amt`,
  `fst_tm`,
  `lst_tm`,
  `etl_tm`
) AS
SELECT `dwm`.`dwm_trade_user_order_research_1d`.`dt`, `dwm`.`dwm_trade_user_order_research_1d`.`user_id`, `dwm`.`dwm_trade_user_order_research_1d`.`sku_id`, `dwm`.`dwm_trade_user_order_research_1d`.`sku_type`, `dwm`.`dwm_trade_user_order_research_1d`.`order_type`, `dwm`.`dwm_trade_user_order_research_1d`.`platform`, `dwm`.`dwm_trade_user_order_research_1d`.`order_status`, `dwm`.`dwm_trade_user_order_research_1d`.`app_version`, `dwm`.`dwm_trade_user_order_research_1d`.`app_language`, `dwm`.`dwm_trade_user_order_research_1d`.`campaign_id`, `dwm`.`dwm_trade_user_order_research_1d`.`campaign_id_v5`, `dwm`.`dwm_trade_user_order_research_1d`.`ad_match_id`, `dwm`.`dwm_trade_user_order_research_1d`.`ad_match_id_v5`, `dwm`.`dwm_trade_user_order_research_1d`.`short_play_id`, `dwm`.`dwm_trade_user_order_research_1d`.`episode`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_tm`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_days`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_device_id`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_country_code`, `dwm`.`dwm_trade_user_order_research_1d`.`reg_platform`, `dwm`.`dwm_trade_user_order_research_1d`.`fst_unlock_sp_id`, `dwm`.`dwm_trade_user_order_research_1d`.`country_code`, `dwm`.`dwm_trade_user_order_research_1d`.`sku_name`, `dwm`.`dwm_trade_user_order_research_1d`.`pay_cnt`, `dwm`.`dwm_trade_user_order_research_1d`.`pay_amt`, `dwm`.`dwm_trade_user_order_research_1d`.`pay_net_amt`, `dwm`.`dwm_trade_user_order_research_1d`.`fst_tm`, `dwm`.`dwm_trade_user_order_research_1d`.`lst_tm`, `dwm`.`dwm_trade_user_order_research_1d`.`etl_tm`
FROM `dwm`.`dwm_trade_user_order_research_1d`
WHERE `dwm`.`dwm_trade_user_order_research_1d`.`dt` <= '2025-12-31' UNION ALL SELECT `dwm`.`dwm_trade_user_order_1d`.`dt`, `dwm`.`dwm_trade_user_order_1d`.`user_id`, `dwm`.`dwm_trade_user_order_1d`.`sku_id`, `dwm`.`dwm_trade_user_order_1d`.`sku_type`, `dwm`.`dwm_trade_user_order_1d`.`order_type`, `dwm`.`dwm_trade_user_order_1d`.`platform`, `dwm`.`dwm_trade_user_order_1d`.`order_status`, `dwm`.`dwm_trade_user_order_1d`.`app_version`, `dwm`.`dwm_trade_user_order_1d`.`app_language`, `dwm`.`dwm_trade_user_order_1d`.`campaign_id`, `dwm`.`dwm_trade_user_order_1d`.`campaign_id_v5`, `dwm`.`dwm_trade_user_order_1d`.`ad_match_id`, `dwm`.`dwm_trade_user_order_1d`.`ad_match_id_v5`, `dwm`.`dwm_trade_user_order_1d`.`short_play_id`, `dwm`.`dwm_trade_user_order_1d`.`episode`, `dwm`.`dwm_trade_user_order_1d`.`reg_tm`, `dwm`.`dwm_trade_user_order_1d`.`reg_days`, `dwm`.`dwm_trade_user_order_1d`.`reg_device_id`, `dwm`.`dwm_trade_user_order_1d`.`reg_country_code`, `dwm`.`dwm_trade_user_order_1d`.`reg_platform`, `dwm`.`dwm_trade_user_order_1d`.`fst_unlock_sp_id`, `dwm`.`dwm_trade_user_order_1d`.`country_code`, `dwm`.`dwm_trade_user_order_1d`.`sku_name`, `dwm`.`dwm_trade_user_order_1d`.`pay_cnt`, `dwm`.`dwm_trade_user_order_1d`.`pay_amt`, `dwm`.`dwm_trade_user_order_1d`.`pay_net_amt`, `dwm`.`dwm_trade_user_order_1d`.`fst_tm`, `dwm`.`dwm_trade_user_order_1d`.`lst_tm`, `dwm`.`dwm_trade_user_order_1d`.`etl_tm`
FROM `dwm`.`dwm_trade_user_order_1d`
WHERE `dwm`.`dwm_trade_user_order_1d`.`dt` >= '2026-01-01';
