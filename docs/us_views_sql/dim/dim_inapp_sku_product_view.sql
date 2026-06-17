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
