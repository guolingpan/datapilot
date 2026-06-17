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
