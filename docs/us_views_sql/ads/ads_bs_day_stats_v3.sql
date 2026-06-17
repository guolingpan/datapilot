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
