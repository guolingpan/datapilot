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
