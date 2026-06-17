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
