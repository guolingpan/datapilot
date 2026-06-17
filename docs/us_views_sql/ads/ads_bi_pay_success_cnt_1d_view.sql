CREATE VIEW `ads`.`ads_bi_pay_success_cnt_1d_view`
(
  `dt`,
  `pay_success_cnt`
) AS
SELECT `dwd`.`dwd_flow_app_event_all_view`.`dt`, count(DISTINCT `dwd`.`dwd_flow_app_event_all_view`.`event_id`) AS `pay_success_cnt`
FROM `dwd`.`dwd_flow_app_event_all_view`
WHERE `dwd`.`dwd_flow_app_event_all_view`.`event_name` IN ('pay_success')
GROUP BY `dwd`.`dwd_flow_app_event_all_view`.`dt`;
