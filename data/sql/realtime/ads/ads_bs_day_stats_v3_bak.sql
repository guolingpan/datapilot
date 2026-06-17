-- starrocks 建表语句 上游表
-- drop table ads.ads_bs_day_stats_v3 ;
-- CREATE TABLE ads.ads_bs_day_stats_v3 (
--   `dt` date NOT NULL COMMENT "统计日期",
--   `all_income` decimal(38, 5) NULL COMMENT "总收入",
--   `all_pay` decimal(38, 5) NULL COMMENT "内购+订阅总收入",
--   `all_ad_income` decimal(38, 5) NULL COMMENT "广告总收入",
--   `all_cost` decimal(38, 5) NULL COMMENT "总消耗",
--   `all_order` decimal(38, 5) NULL COMMENT "内购收入",
--   `all_subscription` decimal(38, 5) NULL COMMENT "订阅收入",
--   `all_income_fix` decimal(38, 5) NULL COMMENT "总收入（修正后）",
--   `all_ad_income_fix` decimal(38, 5) NULL COMMENT "广告总收入（修正后）",
--   `all_income_net` decimal(38, 7) NULL COMMENT "净总收入",
--   `all_cost_net` decimal(38, 9) NULL COMMENT "净总消耗",
--   `create_time` datetime NOT NULL COMMENT "创建时间",
--   `update_time` datetime NOT NULL COMMENT "更新时间"
-- ) ENGINE=OLAP
-- PARTITION BY date_trunc('day', dt)
-- ;


-- ---------------------------------------------------------------------------------------------------------------------
-- all_income_net = all_subscription_net+all_ad_income_fix + all_order*通道费率
-- all_cost_net = spend * (1-rebates)
-- starrocks
-- 小于2024-01-05，则通道费率为0.15，收入比例为0.85
-- 大于等于2024-01-05，则通道费率为0.3，收入比例为0.7


INSERT overwrite ads.ads_bs_day_stats_v3 PARTITION(dt='${date_var}')
SELECT
    '${date_var}' as dt,
    sum( t1.all_income ) AS all_income,
    sum( t1.all_pay ) AS all_pay,
    sum( t1.all_ad_income ) AS all_ad_income,
    sum( t1.spend ) AS all_cost,
    sum( t1.all_order ) AS all_order,
    sum( t1.all_subscription ) AS all_subscription,
    sum( t1.all_income_fix ) AS all_income_fix,
    sum( t1.all_ad_income_fix ) AS all_ad_income_fix,
    sum( t1.all_subscription_net) + sum(t1.all_ad_income_fix)+ sum(case when t1.dt < '2024-01-05' then t1.all_order*0.85 else t1.all_order*0.7 end) AS all_income_net ,
    sum( t1.spend_net) AS all_cost_net ,
    now() as create_time,
    now() as update_time
FROM
    ads.ads_bs_day_report_v3 t1
--     left join
-- (
--     select
--         t2.rebates
--     from ods.hi_rebates_config t2
--     WHERE t2.effective_date <= '${date_var}' and t2.channel_name is null
--     order by
--         t2.effective_date desc
--     limit 1
-- ) t3
-- on 1=1
WHERE
    t1.dt = '${date_var}';
