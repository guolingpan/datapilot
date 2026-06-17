CREATE VIEW `ads`.`ads_bi_financial_data_1m_view`
(
  `月份`,
  `平台`,
  `金币业务充值数量`,
  `金币业务充值金额`,
  `金币业务通道费`,
  `金币业务消耗数量`,
  `金币业务消耗金额`,
  `订阅1周充值金额`,
  `订阅1个月充值金额`,
  `订阅3个月充值金额`,
  `订阅6个月充值金额`,
  `订阅12个月充值金额`,
  `订阅通道费`,
  `充值合计金额`,
  `通道费合计金额`
) AS
SELECT `ord_pay`.`dt` AS `月份`, CASE WHEN (`ord_pay`.`platform` = 1) THEN 'android' WHEN (`ord_pay`.`platform` = 2) THEN 'ios' END AS `平台`, `coin`.`金币业务充值数量`, round(`ord_pay`.`金币业务充值金额`, 2) AS `round(ord_pay.金币业务充值金额, 2)`, round(`ord_pay`.`金币业务通道费`, 2) AS `round(ord_pay.金币业务通道费, 2)`, `coin`.`金币业务消耗数量`, round(`coin`.`金币业务消耗金额`, 2) AS `round(coin.金币业务消耗金额, 2)`, round(`sub`.`订阅1周充值金额`, 2) AS `round(sub.订阅1周充值金额, 2)`, round(`sub`.`订阅1个月充值金额`, 2) AS `round(sub.订阅1个月充值金额, 2)`, round(`sub`.`订阅3个月充值金额`, 2) AS `round(sub.订阅3个月充值金额, 2)`, round(`sub`.`订阅6个月充值金额`, 2) AS `round(sub.订阅6个月充值金额, 2)`, round(`sub`.`订阅12个月充值金额`, 2) AS `round(sub.订阅12个月充值金额, 2)`, round(`sub`.`订阅通道费`, 2) AS `round(sub.订阅通道费, 2)`, round(`ord_pay`.`金币业务充值金额` + `sub`.`订阅金额`, 2) AS `充值合计金额`, round(`ord_pay`.`金币业务通道费` + `sub`.`订阅通道费`, 2) AS `通道费合计金额`
FROM (SELECT date_format(`dwm`.`dwm_trade_user_order_1d`.`dt`, '%Y%m') AS `dt`, `dwm`.`dwm_trade_user_order_1d`.`platform`, sum(`dwm`.`dwm_trade_user_order_1d`.`pay_amt`) AS `金币业务充值金额`, (sum(`dwm`.`dwm_trade_user_order_1d`.`pay_amt`)) - (sum(`dwm`.`dwm_trade_user_order_1d`.`pay_net_amt`)) AS `金币业务通道费`
FROM `dwm`.`dwm_trade_user_order_1d`
WHERE (`dwm`.`dwm_trade_user_order_1d`.`dt` >= '2025-04-19') AND (`dwm`.`dwm_trade_user_order_1d`.`order_status` IN (2, 5))
GROUP BY 1, 2) `ord_pay` LEFT OUTER JOIN (SELECT date_format(`dwd`.`a`.`create_time`, '%Y%m') AS `dt`, `dim`.`b`.`platform`, sum(if(`dwd`.`a`.`source` IN (3, 23), `dwd`.`a`.`bonus`, 0)) AS `金币业务充值数量`, sum(if(`dwd`.`a`.`source` = 11, `dwd`.`a`.`bonus`, 0)) AS `金币业务消耗数量`, (sum(if(`dwd`.`a`.`source` = 11, `dwd`.`a`.`bonus`, 0))) / 100 AS `金币业务消耗金额`
FROM `dwd`.`dwd_grant_bs_bonus_record_view` AS `a` LEFT OUTER JOIN `dim`.`dim_user_account_view` AS `b` ON `dwd`.`a`.`user_id` = `dim`.`b`.`user_id`
WHERE ((`dwd`.`a`.`create_time` >= '2025-04-19') AND (`dwd`.`a`.`source` IN (3, 23, 11))) AND (`dwd`.`a`.`gold_type` = 1)
GROUP BY 1, 2) `coin` ON (`ord_pay`.`dt` = `coin`.`dt`) AND (`ord_pay`.`platform` = `coin`.`platform`) LEFT OUTER JOIN (SELECT date_format(`dwm`.`a`.`dt`, '%Y%m') AS `dt`, `dwm`.`a`.`platform`, sum(if(`dim`.`b`.`duration` = 7, `dwm`.`a`.`pay_amt`, 0)) AS `订阅1周充值金额`, sum(if(`dim`.`b`.`duration` = 31, `dwm`.`a`.`pay_amt`, 0)) AS `订阅1个月充值金额`, 0 AS `订阅3个月充值金额`, 0 AS `订阅6个月充值金额`, sum(if(`dim`.`b`.`duration` = 365, `dwm`.`a`.`pay_amt`, 0)) AS `订阅12个月充值金额`, (sum(`dwm`.`a`.`pay_amt`)) - (sum(`dwm`.`a`.`pay_net_amt`)) AS `订阅通道费`, sum(`dwm`.`a`.`pay_amt`) AS `订阅金额`
FROM `dwm`.`dwm_trade_user_subscribe_1d` AS `a` LEFT OUTER JOIN `dim`.`dim_sub_product_info_view` AS `b` ON `dwm`.`a`.`product_id` = `dim`.`b`.`product_id`
WHERE (`dwm`.`a`.`dt` >= '2025-04-19') AND (`dwm`.`a`.`status` IN (1, 2, 5))
GROUP BY 1, 2) `sub` ON (`ord_pay`.`dt` = `sub`.`dt`) AND (`ord_pay`.`platform` = `sub`.`platform`);
