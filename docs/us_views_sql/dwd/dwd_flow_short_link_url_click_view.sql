CREATE VIEW `dwd`.`dwd_flow_short_link_url_click_view`
(
  `dt` COMMENT "日期，分区字段",
  `id` COMMENT "id",
  `ip` COMMENT "ip",
  `link_id` COMMENT "链接id",
  `link_type` COMMENT "链接类型",
  `platform` COMMENT "平台 1-安卓 2-ios",
  `request_time` COMMENT "请求时间",
  `short_link_url` COMMENT "请求url",
  `ua` COMMENT "请求头"
) AS
SELECT `src`.`src_short_link_url_click`.`dt`, `src`.`src_short_link_url_click`.`id`, `src`.`src_short_link_url_click`.`ip`, `src`.`src_short_link_url_click`.`link_id`, `src`.`src_short_link_url_click`.`link_type`, `src`.`src_short_link_url_click`.`platform`, hours_add(`src`.`src_short_link_url_click`.`request_time`, 8) AS `request_time`, `src`.`src_short_link_url_click`.`short_link_url`, `src`.`src_short_link_url_click`.`ua`
FROM `src`.`src_short_link_url_click`;
