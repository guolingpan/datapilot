CREATE VIEW `dim`.`dim_mg_marketing_campaign_view`
(
  `id`,
  `campaign_name` COMMENT "活动名称",
  `language_code` COMMENT "语言",
  `link_url` COMMENT "活动链接",
  `link_id` COMMENT "活动链接ID,此Id为雪花生成",
  `background_pic_url` COMMENT "活动背景图",
  `commodity_type` COMMENT "商品模块，1：sku商品，2：订阅商品",
  `sku_commodity_title` COMMENT "sku商品模块标题",
  `sku_commodity_pic_url` COMMENT "sku商品底图",
  `subscription_commodity_title` COMMENT "订阅商品模块标题",
  `subscription_commodity_pic_url` COMMENT "订阅商品底图",
  `explanation_up_color` COMMENT "活动说明（上）背景颜色",
  `explanation_down_color` COMMENT "活动说明（下）背景颜色",
  `help_link` COMMENT "帮助链接",
  `explanation` COMMENT "活动说明",
  `sku_commodity_param` COMMENT "sku参数配置,它是一个json串，对应的属性有:模块标题文字颜色-modelTitleColor,商品说明文字颜色-productExplainColor,角标文字颜色-subscriptColor,角标左颜色-subscriptLeftColor,角标右颜色-subscriptRightColor,按钮颜色-buttonColor,商品上颜色-productUpColor,商品下颜色-productDownColor",
  `subscription_commodity_param` COMMENT "订阅参数配置,它是一个json串，对应的属性有:模块标题文字颜色-modelTitleColor,商品标题文字颜色-productTitleColor,商品说明文字颜色-productExplainColor,续定文字颜色-reNewColor,角标文字颜色-subscriptColor,角标左颜色-subscriptLeftColor,角标右颜色-subscriptRightColor,按钮颜色-buttonColor,按钮左颜色-buttonLeftColor,按钮右颜色-buttonRightColor,商品上颜色-productUpColor,商品下颜色-productDownColor",
  `member_commodity_param` COMMENT "会员参数配置,它是一个json串，对应的属性有:模块标题-modelTitleName,模块标题颜色-modelTitleColor,模块上颜色-modelUpColor,模块下颜色-modelDownColor",
  `create_time` COMMENT "创建时间",
  `create_by` COMMENT "新增者",
  `update_time` COMMENT "更新时间",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除",
  `page_title` COMMENT "页面标题"
) AS
SELECT `ods`.`ods_mg_marketing_campaign`.`id`, `ods`.`ods_mg_marketing_campaign`.`campaign_name`, `ods`.`ods_mg_marketing_campaign`.`language_code`, `ods`.`ods_mg_marketing_campaign`.`link_url`, `ods`.`ods_mg_marketing_campaign`.`link_id`, `ods`.`ods_mg_marketing_campaign`.`background_pic_url`, `ods`.`ods_mg_marketing_campaign`.`commodity_type`, `ods`.`ods_mg_marketing_campaign`.`sku_commodity_title`, `ods`.`ods_mg_marketing_campaign`.`sku_commodity_pic_url`, `ods`.`ods_mg_marketing_campaign`.`subscription_commodity_title`, `ods`.`ods_mg_marketing_campaign`.`subscription_commodity_pic_url`, `ods`.`ods_mg_marketing_campaign`.`explanation_up_color`, `ods`.`ods_mg_marketing_campaign`.`explanation_down_color`, `ods`.`ods_mg_marketing_campaign`.`help_link`, `ods`.`ods_mg_marketing_campaign`.`explanation`, `ods`.`ods_mg_marketing_campaign`.`sku_commodity_param`, `ods`.`ods_mg_marketing_campaign`.`subscription_commodity_param`, `ods`.`ods_mg_marketing_campaign`.`member_commodity_param`, hours_add(`ods`.`ods_mg_marketing_campaign`.`create_time`, 8) AS `create_time`, `ods`.`ods_mg_marketing_campaign`.`create_by`, hours_add(`ods`.`ods_mg_marketing_campaign`.`update_time`, 8) AS `update_time`, `ods`.`ods_mg_marketing_campaign`.`update_by`, `ods`.`ods_mg_marketing_campaign`.`del_flag`, `ods`.`ods_mg_marketing_campaign`.`page_title`
FROM `ods`.`ods_mg_marketing_campaign`;
