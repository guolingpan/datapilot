

--  drop table if exists dwd.dwd_reg_ad_revenue_1d;
-- CREATE TABLE dwd.dwd_reg_ad_revenue_1d (
--     `campaign_id` string COMMENT '推广系列Id',
--     `dt` date COMMENT '统计日期',
--     `reg_date` date COMMENT '注册日期',
--     `country_code` string COMMENT '投放国家',
--     `all_ad_income` DECIMAL(20,5) COMMENT '广告总收入',
--     `all_ad_income_fix` DECIMAL(20,5) COMMENT '广告总收入（修正后）'
-- )
--     PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH (country_code)
-- PROPERTIES (
--     "enable_persistent_index" = "true"
-- );





INSERT OVERWRITE dwd.dwd_reg_ad_revenue_1d PARTITION(dt='${date_var}')
select campaign_id,dt,reg_date,country_code,
       sum(all_ad_income),sum(all_ad_income_fix)
from
    (select t1.campaign_id as campaign_id,t1.dt as dt,t1.reg_date as reg_date,ifnull(coalesce(t1.country_code,t2.country_code),0) as country_code,
            ifnull(coalesce(t1.ad_unit_id,t2.ad_unit_id),0) as ad_unit_id,t1.all_ad_income as all_ad_income,t1.all_ad_income*COALESCE(t2.estimatedEarnings/t2.all_ad_income,1) as all_ad_income_fix
     from
         (SELECT
              tb.reg_date as reg_date,
              tb.statistic_date as dt,
              tb.campaign_id  as campaign_id,
              tb.country_code,
              SUM(tb.dollar) all_ad_income,
              tb.ad_unit_id as ad_unit_id
          FROM (
                   SELECT hu.uid as user_id,
                          hel.dollar as dollar,
                          hel.ad_unit_id as ad_unit_id,
                          hel.statistic_date statistic_date,
                          to_date(hours_add(hu.create_time, 8)) AS reg_date,
                          COALESCE(hu.country_code, '') country_code,
                          COALESCE(vam.campaign_id, '') campaign_id
                   FROM (
                            select
                                DISTINCT(event_id) as id,
                                        get_json_double(event_extra, 'ecpm') as dollar,
                                        get_json_string(event_extra, 'ad_unit_id') as ad_unit_id,
                                        day statistic_date,
                                        uid
                            from src.src_app_event_all  final
                            where event_name = 'ad_impressions'
                              AND day = '${date_var}'
                              AND get_json_double(event_extra, 'ecpm') > 0
                        ) hel
                            LEFT JOIN (
                       select id uid,
                              ifnull(user_id,0) user_id,
                              create_time,
                              country_code
                       from ods.ods_bs_user final
                   ) hu ON hel.uid = hu.user_id
                            LEFT JOIN (
                       select user_id,  campaign_id
                       from ods.ods_bs_ad_match  where is_stat_report = 1
                   ) vam ON hu.uid =vam.user_id
               ) tb
          GROUP BY tb.reg_date,
                   tb.statistic_date,
                   tb.country_code,
                   tb.campaign_id,
                   tb.ad_unit_id) t1
             full join
         (select t1.country_code as country_code,
                 t1.ad_unit_id as ad_unit_id,
                 estimatedEarnings,
                 all_ad_income
          from
              (SELECT
                   tb.country_code,ad_unit_id,
                   SUM(tb.dollar) all_ad_income
               FROM (
                        SELECT hu.uid as user_id,
                               hel.dollar as dollar,
                               hel.ad_unit_id as ad_unit_id,
                               hel.statistic_date statistic_date,
                               to_date(hours_add(hu.create_time, 8)) AS reg_date,
                               COALESCE(hu.country_code, '') country_code,
                               COALESCE(vam.campaign_id, '') campaign_id
                        FROM (
                                 select
                                     DISTINCT(event_id) as id,
                                             get_json_double(event_extra, 'ecpm') as dollar,
                                             get_json_string(event_extra, 'ad_unit_id') as ad_unit_id,
                                             day statistic_date,
                                             uid
                                 from src.src_app_event_all  final
                                 where event_name = 'ad_impressions'
                                   AND day = '${date_var}'
                                   AND get_json_double(event_extra, 'ecpm') > 0
                             ) hel
                                 LEFT JOIN (
                            select id uid,
                                   ifnull(user_id,0) user_id,
                                   create_time,
                                   country_code
                            from ods.ods_bs_user final
                        ) hu ON hel.uid = hu.user_id
                                 LEFT JOIN (
                            select user_id,  campaign_id
                            from ods.ods_bs_ad_match  where is_stat_report = 1
                        ) vam ON hu.uid =vam.user_id
                    ) tb
               GROUP BY
                   tb.country_code,ad_unit_id) t1
                  join
              (select
                   sum(ifnull(estimated_earnings,0)) estimatedEarnings,
                   country,
                   ad_unit
               from ods.ods_mg_admob_income
               where stat_date = '${date_var}'
               group by country,
                        ad_unit) t2
              on t1.country_code = t2.country and t1.ad_unit_id = t2.ad_unit) t2
         on t1.country_code = t2.country_code and t1.ad_unit_id = t2.ad_unit_id ) t7
group by campaign_id,dt,reg_date,country_code