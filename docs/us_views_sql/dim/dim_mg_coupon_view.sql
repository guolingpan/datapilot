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
