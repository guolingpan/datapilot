
--  drop table if exists ads.ads_bs_income_reg_day_report_v2;
-- CREATE TABLE ads.ads_bs_income_reg_day_report_v2 (
--   `reg_date` date COMMENT '注册日期',
--   `dt` date COMMENT '统计日期',
--   `country_code` string COMMENT '投放国家',
--   `campaign_id` string COMMENT '推广系列Id',
--   `all_income` DECIMAL(20,5) COMMENT '总收入',
--   `all_pay` DECIMAL(20,5) COMMENT '内购+订阅收入',
--   `all_ad_income` DECIMAL(20,5) COMMENT '广告总收入',
--   `days` int COMMENT '注册日期和统计日期差值',
--   `create_time` datetime COMMENT '创建时间',
--   `update_time` datetime COMMENT '更新时间',
--   `all_order` DECIMAL(20,5) COMMENT '内购收入',
--   `all_subscription` DECIMAL(20,5) COMMENT '订阅收入',
--   `all_subscription_net` DECIMAL(20,5) COMMENT '订阅净收入',
--   `all_income_fix` DECIMAL(20,5) COMMENT '总收入（修正后）',
--   `all_ad_income_fix` DECIMAL(20,5) COMMENT '广告总收入（修正后）'
-- )
--     PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH (country_code)
-- PROPERTIES (
--     "enable_persistent_index" = "true"
-- );


INSERT overwrite ads.ads_bs_income_reg_day_report_v2_bak PARTITION(dt='${date_var}')
select * from
    (select ifnull(t1.reg_date,''),
            ifnull(t1.dt,''),
            ifnull(t1.country_code,''),
            ifnull(t1.campaign_id,''),
            (ifnull(all_pay,0.00000)+ifnull(all_ad_income,0.00000)) as all_income,
            ifnull(all_pay,0.00000),
            ifnull(all_ad_income,0.00000),
            datediff(t1.dt,t1.reg_date),
            now(),
            now(),
            ifnull(all_order,0.00000),
            ifnull(all_subscription,0.00000),
            ifnull(all_subscription_net,0.00000),
            (ifnull(all_pay,0.00000)+ifnull(all_ad_income_fix,0.00000)) as all_income_fix,
            ifnull(all_ad_income_fix,0.00000)
     from
         dwd.dwd_reg_payment_1d t1
             left outer join
         dwd.dwd_reg_ad_revenue_1d t2
         on t1.campaign_id = t2.campaign_id and t1.country_code = t2.country_code
             and t1.dt = t2.dt and t1.reg_date = t2.reg_date
     where t1.dt = '${date_var}') t1
union
(select ifnull(t1.reg_date,''),
        ifnull(t1.dt,''),
        ifnull(t1.country_code,''),
        ifnull(t1.campaign_id,''),
        (ifnull(all_pay,0.00000)+ifnull(all_ad_income,0.00000)) as all_income,
        ifnull(all_pay,0.00000),
        ifnull(all_ad_income,0.00000),
        datediff(t1.dt,t1.reg_date),
        now(),
        now(),
        ifnull(all_order,0.00000),
        ifnull(all_subscription,0.00000),
        ifnull(all_subscription_net,0.00000),
        (ifnull(all_pay,0.00000)+ifnull(all_ad_income_fix,0.00000)) as all_income_fix,
        ifnull(all_ad_income_fix,0.00000)
 from
     dwd.dwd_reg_ad_revenue_1d t1
         left outer join
     dwd.dwd_reg_payment_1d t2
     on t1.campaign_id = t2.campaign_id and t1.country_code = t2.country_code
         and t1.dt = t2.dt and t1.reg_date = t2.reg_date
 where t1.dt = '${date_var}')