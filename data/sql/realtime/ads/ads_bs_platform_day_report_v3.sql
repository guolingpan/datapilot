/*

CREATE VIEW `ads_bs_platform_day_report_v5` (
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
  `
  is_del` COMMENT "ck字段，迁移保留"
) AS
SELECT
  `ads`.`ads_bs_day_report_v5`.`dt`,
  `ads`.`ads_bs_day_report_v5`.`country_code`,
  `ads`.`ads_bs_day_report_v5`.`platform`,
  sum(`ads`.`ads_bs_day_report_v5`.`all_pay`) AS `all_pay`,
  sum(`ads`.`ads_bs_day_report_v5`.`all_order`) AS `all_order`,
  sum(`ads`.`ads_bs_day_report_v5`.`pay_net_amt`) AS `pay_net_amt`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`new_user_pay_net_amt`
  ) AS `new_user_pay_net_amt`,
  sum(`ads`.`ads_bs_day_report_v5`.`all_subscription`) AS `all_subscription`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`all_subscription_net`
  ) AS `all_subscription_net`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`new_user_subscription_net`
  ) AS `new_user_subscription_net`,
  sum(`ads`.`ads_bs_day_report_v5`.`new_user_pay`) AS `new_user_pay`,
  sum(`ads`.`ads_bs_day_report_v5`.`new_user_order`) AS `new_user_order`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`new_user_subscription`
  ) AS `new_user_subscription`,
  sum(`ads`.`ads_bs_day_report_v5`.`pay_user_count`) AS `pay_user_count`,
  sum(`ads`.`ads_bs_day_report_v5`.`order_user_count`) AS `order_user_count`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`subscription_user_count`
  ) AS `subscription_user_count`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`new_user_pay_count`
  ) AS `new_user_pay_count`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`new_user_order_count`
  ) AS `new_user_order_count`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`new_user_subscription_count`
  ) AS `new_user_subscription_count`,
  sum(`ads`.`ads_bs_day_report_v5`.`all_ad_income`) AS `all_ad_income`,
  sum(`ads`.`ads_bs_day_report_v5`.`new_ad_income`) AS `new_ad_income`,
  sum(`ads`.`ads_bs_day_report_v5`.`all_ad_income_fix`) AS `all_ad_income_fix`,
  sum(`ads`.`ads_bs_day_report_v5`.`new_ad_income_fix`) AS `new_ad_income_fix`,
  sum(`ads`.`ads_bs_day_report_v5`.`active_user_count`) AS `active_user_count`,
  sum(`ads`.`ads_bs_day_report_v5`.`new_user_count`) AS `new_user_count`,
  sum(`ads`.`ads_bs_day_report_v5`.`pv`) AS `pv`,
  sum(`ads`.`ads_bs_day_report_v5`.`button_clicks`) AS `button_clicks`,
  sum(`ads`.`ads_bs_day_report_v5`.`spend`) AS `spend`,
  sum(`ads`.`ads_bs_day_report_v5`.`spend_net`) AS `spend_net`,
  sum(`ads`.`ads_bs_day_report_v5`.`clicks`) AS `clicks`,
  sum(`ads`.`ads_bs_day_report_v5`.`gross_impressions`) AS `gross_impressions`,
  sum(`ads`.`ads_bs_day_report_v5`.`impressions`) AS `impressions`,
  max(`ads`.`ads_bs_day_report_v5`.`cost_update_time`) AS `update_time`,
  (
    ifnull(sum(`ads`.`ads_bs_day_report_v5`.`all_pay`), 0)
  ) + (
    ifnull(
      sum(`ads`.`ads_bs_day_report_v5`.`all_ad_income`),
      0
    )
  ) AS `all_income`,
  sum(`ads`.`ads_bs_day_report_v5`.`new_user_income`) AS `new_user_income`,
  (
    ifnull(sum(`ads`.`ads_bs_day_report_v5`.`all_pay`), 0)
  ) + (
    ifnull(
      sum(`ads`.`ads_bs_day_report_v5`.`all_ad_income_fix`),
      0
    )
  ) AS `all_income_fix`,
  sum(
    `ads`.`ads_bs_day_report_v5`.`new_user_income_fix`
  ) AS `new_user_income_fix`,
  now() AS `create_time`,
  NULL AS `ver`,
  NULL AS `is_del`
FROM
  `ads`.`ads_bs_day_report_v5`
GROUP BY
  `ads`.`ads_bs_day_report_v5`.`dt`,
  `ads`.`ads_bs_day_report_v5`.`country_code`,
  `ads`.`ads_bs_day_report_v5`.`platform`;
;
*/