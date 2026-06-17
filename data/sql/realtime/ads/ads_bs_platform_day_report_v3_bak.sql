-- CREATE TABLE shorttvData.hi_platform_day_report_v3 (
-- 	`id` Int64 COMMENT '主键ID',
-- 	`dt` Date COMMENT '日期',
-- 	`country_code` String COMMENT '投放国家',
-- 	`platform` Int64 COMMENT '平台',
-- 	`spend` Float64 COMMENT '总消耗',
-- 	`clicks` Int64 COMMENT '点击数',
-- 	`impressions` Int64 COMMENT '展示数',
-- 	`gross_impressions` Int64 COMMENT '总展示数（包括无效展示）',
-- 	`pv` Int64 COMMENT '落地页PV',
-- 	`button_clicks` Int64 COMMENT '按钮点击次数',
-- 	`all_income` Float64 COMMENT '总收入',
-- 	`all_pay` Float64 COMMENT '内购+订阅总收入',
-- 	`all_ad_income` Float64 COMMENT '广告总收入',
-- 	`new_user_income` Float64 COMMENT '新用户收入',
-- 	`new_user_pay` Float64 COMMENT '新用户内购收入',
-- 	`new_ad_income` Float64 COMMENT '新用户广告收入',
-- 	`new_user_count` Int64 COMMENT '新增用户数',
-- 	`new_user_pay_count` Int64 COMMENT '新增充值用户数',
-- 	`pay_user_count` Int64 COMMENT '充值用户数',
-- 	`active_user_count` Int64 COMMENT '活跃用户数',
-- 	`create_time` DateTime COMMENT '创建时间',
-- 	`update_time` DateTime COMMENT '更新时间',
-- 	`all_order` Float64 COMMENT '内购收入',
-- 	`all_subscription` Float64 COMMENT '订阅收入',
-- 	`new_user_order` Float64 COMMENT '新用户内购收入',
-- 	`new_user_subscription` Float64 COMMENT '新用户订阅收入',
-- 	`order_user_count` Int64 COMMENT '内购用户数',
-- 	`subscription_user_count` Int64 COMMENT '订阅用户数',
-- 	`new_user_order_count` Int64 COMMENT '新增内购用户数',
-- 	`new_user_subscription_count` Int64 COMMENT '新增用订阅户数',
-- 	`all_income_fix` Float64 COMMENT '总收入（修正后）',
-- 	`all_ad_income_fix` Float64 COMMENT '广告总收入（修正后）',
-- 	`new_user_income_fix` Float64 COMMENT '新用户收入（修正后）',
-- 	`new_ad_income_fix` Float64 COMMENT '新用户广告收入（修正后）',
-- 	`ver` Int64,
-- 	`is_del` UInt8
-- 	) ENGINE = Distributed (
-- 	'ch_cluster',
-- 	'shorttvData',
-- 'l_hi_platform_day_report_v3',
-- intHash64 ( id ))


-- CREATE TABLE shorttvData.hi_day_report_v3 (
-- 	`id` Int64 COMMENT '主键ID',
-- 	`dt` Date COMMENT '日期',
-- 	`country_code` String COMMENT '投放国家',
-- 	`campaign_id` String COMMENT '推广系列Id',
-- 	`campaign_name` String COMMENT '推广系列名称',
-- 	`spend` Float64 COMMENT '总消耗',
-- 	`clicks` Int64 COMMENT '点击数',
-- 	`impressions` Int64 COMMENT '展示数',
-- 	`gross_impressions` Int64 COMMENT '总展示数（包括无效展示）',
-- 	`pv` Int64 COMMENT '落地页PV',
-- 	`button_clicks` Int64 COMMENT '按钮点击次数',
-- 	`all_income` Float64 COMMENT '总收入',
-- 	`all_pay` Float64 COMMENT '内购总收入',
-- 	`all_ad_income` Float64 COMMENT '广告总收入',
-- 	`new_user_income` Float64 COMMENT '新用户收入',
-- 	`new_user_pay` Float64 COMMENT '新用户内购收入',
-- 	`new_ad_income` Float64 COMMENT '新用户广告收入',
-- 	`new_user_count` Int64 COMMENT '新增用户数',
-- 	`new_user_pay_count` Int64 COMMENT '新增充值用户数',
-- 	`pay_user_count` Int64 COMMENT '充值用户数',
-- 	`active_user_count` Int64 COMMENT '活跃用户数',
-- 	`create_time` DateTime COMMENT '创建时间',
-- 	`update_time` DateTime COMMENT '更新时间',
-- 	`cost_update_time` DateTime COMMENT '消耗更新时间',
-- 	`new_user_ad_count` Int64 COMMENT '新增广告用户数',
-- 	`user_ad_count` Int64 COMMENT '广告用户数',
-- 	`all_order` Float64 COMMENT '内购收入',
-- 	`all_subscription` Float64 COMMENT '订阅收入',
-- 	`all_subscription_net` Float64 COMMENT '订阅净收入',
-- 	`new_user_order` Float64 COMMENT '新用户内购收入',
-- 	`new_user_subscription` Float64 COMMENT '新用户订阅收入',
-- 	`new_user_subscription_net` Float64 COMMENT '新用户订阅净收入',
-- 	`order_user_count` Int64 COMMENT '内购用户数',
-- 	`subscription_user_count` Int64 COMMENT '订阅用户数',
-- 	`new_user_order_count` Int64 COMMENT '新增内购用户数',
-- 	`new_user_subscription_count` Int64 COMMENT '新增用订阅户数',
-- 	`all_income_fix` Float64 COMMENT '总收入（修正后）',
-- 	`all_ad_income_fix` Float64 COMMENT '广告总收入（修正后）',
-- 	`new_user_income_fix` Float64 COMMENT '新用户收入（修正后）',
-- 	`new_ad_income_fix` Float64 COMMENT '新用户广告收入（修正后）',
-- 	`platform` Int64 COMMENT '平台 1-安卓 2-ios',
-- 	`ver` Int64,
-- 	`is_del` UInt8
-- 	) ENGINE = Distributed (
-- 	'ch_cluster',
-- 	'shorttvData',
-- 'l_hi_day_report_v3_1',
-- sipHash64 ( campaign_id ))

-- -------------------------------------------------------------------------------------------------------------
-- 明细表
-- CREATE TABLE ads.ads_bs_platform_day_report_v3 (
--   `dt` DATE COMMENT '日期',
--   `country_code` varchar(10) NOT NULL COMMENT "投放国家",
--   `platform` bigint(20) NOT NULL COMMENT "平台",
--   `all_pay` decimal(38, 9) NULL COMMENT "内购+订阅总收入",
--   `all_order` decimal(38, 9) NULL COMMENT "内购收入",
--   `all_subscription` decimal(38, 9) NULL COMMENT "订阅收入",
--   `new_user_pay` decimal(38, 9) NULL COMMENT "新用户内购收入",
--   `new_user_order` decimal(38, 9) NULL COMMENT "新用户内购收入",
--   `new_user_subscription` decimal(38, 9) NULL COMMENT "新用户订阅收入",
--   `pay_user_count` bigint(20) NULL COMMENT "充值用户数",
--   `order_user_count` bigint(20) NULL COMMENT "内购用户数",
--   `subscription_user_count` bigint(20) NULL COMMENT "订阅用户数",
--   `new_user_pay_count` bigint(20) NULL COMMENT "新增充值用户数",
--   `new_user_order_count` bigint(20) NULL COMMENT "新增内购用户数",
--   `new_user_subscription_count` bigint(20) NULL COMMENT "新增用订阅户数",
--   `all_ad_income` decimal(38, 9) NULL COMMENT "广告总收入",
--   `new_ad_income` decimal(38, 9) NULL COMMENT "新用户广告收入",
--   `all_ad_income_fix` decimal(38, 9) NULL COMMENT "广告总收入（修正后）",
--   `new_ad_income_fix` decimal(38, 9) NULL COMMENT "新用户广告收入（修正后）",
--   `active_user_count` bigint(20) NULL COMMENT "活跃用户数",
--   `new_user_count` bigint(20) NULL COMMENT "新增用户数",
--   `pv` bigint(20) NULL COMMENT "落地页PV",
--   `button_clicks` bigint(20) NULL COMMENT "按钮点击次数",
--   `spend` decimal(38, 9) NULL COMMENT "总消耗",
--   `clicks` bigint(20) NULL COMMENT "点击数",
--   `gross_impressions` bigint(20) NULL COMMENT "总展示数（包括无效展示）",
--   `impressions` bigint(20) NULL COMMENT "展示数",
--   `update_time` datetime NULL COMMENT "更新时间",
--   `all_income` decimal(38, 9) NULL COMMENT "总收入",
--   `new_user_income` decimal(38, 9) NULL COMMENT "新用户收入",
--   `all_income_fix` decimal(38, 9) NULL COMMENT "总收入（修正后）",
--   `new_user_income_fix` decimal(38, 9) NULL COMMENT "新用户收入（修正后）",
--   `create_time` DATETIME COMMENT '创建时间',  --
--   `ver` INT COMMENT 'ck字段，迁移保留',  --
--   `is_del` TINYINT COMMENT 'ck字段，迁移保留'  --
-- ) ENGINE=OLAP
-- DUPLICATE KEY(`dt`,`country_code`)
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY RANDOM




-- 历史补数
-- truncate table ads.ads_bs_platform_day_report_v3 ;
-- INSERT overwrite ads.ads_bs_platform_day_report_v3
-- select
--     dt as dt,
--     country_code ,
--     platform,
--     -- 9.1 计算支付数据，使用hi_day_report_v3数据求和，查询ck
--     sum(all_pay) as all_pay,
--     sum(all_order) as all_order,
--     sum(all_subscription) as all_subscription,
--     sum(new_user_pay) as new_user_pay,
--     sum(new_user_order) as new_user_order,
--     sum(new_user_subscription) as new_user_subscription,
--     sum(pay_user_count) as pay_user_count,
--     sum(order_user_count) as order_user_count,
--     sum(subscription_user_count) as subscription_user_count,
--     sum(new_user_pay_count) as new_user_pay_count,
--     sum(new_user_order_count) as new_user_order_count,
--     sum(new_user_subscription_count) as new_user_subscription_count,
--     -- 9.2 计算广告收入，使用hi_day_report_v3数据求和，查询ck
--     SUM(all_ad_income) as all_ad_income,
--     SUM(new_ad_income) as new_ad_income,
--     SUM(all_ad_income_fix) as all_ad_income_fix,
--     SUM(new_ad_income_fix) as new_ad_income_fix,
--     -- 9.3 计算活跃用户数，使用hi_day_report_v3数据求和，查询ck
--     sum(active_user_count) as active_user_count,
--     -- 9.4 计算新增用户数，使用hi_day_report_v3数据求和，查询ck
--     sum(new_user_count) as new_user_count,
--     -- 9.5 计算广告点击数据，使用hi_day_report_v3数据求和，查询ck
--     sum(pv) as pv,
--     sum(button_clicks) as button_clicks,
--     -- 9.6 计算消耗数据，使用hi_day_report_v3数据求和，查询ck
--     sum(spend) as spend,
--     sum(clicks) as clicks,
--     sum(gross_impressions) as gross_impressions,
--     sum(impressions) as impressions,
--     max(cost_update_time) as update_time,
--     -- 其他字段
--     max(all_income) as all_income,
--     max(new_user_income) as new_user_income,
--     max(all_income_fix) as all_income_fix,
--     max(new_user_income_fix) as new_user_income_fix,
--     now() as create_time,
--     null as ver,
--     null as is_del
-- from
--     ads.ads_bs_day_report_v3
-- group by
--     dt,
--     country_code,
--     platform
-- ;



-- 执行1天数据
INSERT overwrite ads.ads_bs_platform_day_report_v3 PARTITION(dt='${date_var}')
select
    '${date_var}' as dt,
    country_code ,
    platform,
    -- 9.1 计算支付数据，使用hi_day_report_v3数据求和，查询ck
    sum(all_pay) as all_pay,
    sum(all_order) as all_order,
    sum(all_subscription) as all_subscription,
    sum(new_user_pay) as new_user_pay,
    sum(new_user_order) as new_user_order,
    sum(new_user_subscription) as new_user_subscription,
    sum(pay_user_count) as pay_user_count,
    sum(order_user_count) as order_user_count,
    sum(subscription_user_count) as subscription_user_count,
    sum(new_user_pay_count) as new_user_pay_count,
    sum(new_user_order_count) as new_user_order_count,
    sum(new_user_subscription_count) as new_user_subscription_count,
    -- 9.2 计算广告收入，使用hi_day_report_v3数据求和，查询ck
    SUM(all_ad_income) as all_ad_income,
    SUM(new_ad_income) as new_ad_income,
    SUM(all_ad_income_fix) as all_ad_income_fix,
    SUM(new_ad_income_fix) as new_ad_income_fix,
    -- 9.3 计算活跃用户数，使用hi_day_report_v3数据求和，查询ck
    sum(active_user_count) as active_user_count,
    -- 9.4 计算新增用户数，使用hi_day_report_v3数据求和，查询ck
    sum(new_user_count) as new_user_count,
    -- 9.5 计算广告点击数据，使用hi_day_report_v3数据求和，查询ck
    sum(pv) as pv,
    sum(button_clicks) as button_clicks,
    -- 9.6 计算消耗数据，使用hi_day_report_v3数据求和，查询ck
    sum(spend) as spend,
    sum(clicks) as clicks,
    sum(gross_impressions) as gross_impressions,
    sum(impressions) as impressions,
    max(cost_update_time) as update_time,
    -- 其他字段
    ifnull(sum(all_pay),0) + ifnull(sum(all_ad_income),0) as all_income,
    sum(new_user_income) as new_user_income,
    ifnull(sum(all_pay),0) + ifnull(sum(all_ad_income_fix),0) all_income_fix,
    sum(new_user_income_fix) as new_user_income_fix,
    now() as create_time,
    null as ver,
    null as is_del
from
    ads.ads_bs_day_report_v3
where
    dt = '${date_var}'
group by
    country_code,
    platform
;
