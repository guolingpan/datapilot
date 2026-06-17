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
