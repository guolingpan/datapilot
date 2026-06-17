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
