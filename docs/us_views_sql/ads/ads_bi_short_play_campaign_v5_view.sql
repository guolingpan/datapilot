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
