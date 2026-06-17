

/*
 CREATE TABLE dwd.dwd_platform_ad_revenue_1d (
   platform int,
   dt date,
   country_code string,
   all_ad_income DECIMAL(20,5),
   new_ad_income DECIMAL(20,5),
   all_ad_income_fix DECIMAL(20,5),
   new_ad_income_fix DECIMAL(20,5)
 )
     PARTITION BY date_trunc('day', dt)
 DISTRIBUTED BY HASH (country_code) BUCKETS 1
 PROPERTIES (
   "compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
 );
*/



insert overwrite dwd.dwd_platform_ad_revenue_1d PARTITION(dt='${date_var}')
select platform,dt,country_code,
       sum(all_ad_income),sum(new_ad_income),sum(all_ad_income_fix),sum(new_ad_income_fix)
from
    (select t1.platform as platform,t1.dt as dt,ifnull(coalesce(t1.country_code,t2.country_code),0) as country_code,
            ifnull(coalesce(t1.ad_unit_id,t2.ad_unit_id),0) as ad_unit_id,t1.all_ad_income as all_ad_income,
            t1.new_ad_income as new_ad_income,t1.all_ad_income*COALESCE(t2.estimatedEarnings/t2.all_ad_income,1) as all_ad_income_fix,
            t1.new_ad_income*COALESCE(t2.estimatedEarnings/t2.all_ad_income,1) as new_ad_income_fix
     from
         (SELECT
              tb.statistic_date as dt,
              tb.platform as platform,
              tb.country_code,
              SUM(tb.dollar) all_ad_income,
              SUM(if(tb.reg_date = tb.statistic_date,tb.dollar,0)) new_ad_income,
              tb.ad_unit_id as ad_unit_id
          FROM (
                   SELECT  hu.uid as user_id,
                           hel.dollar as dollar,
                           hel.ad_unit_id as ad_unit_id,
                           hel.statistic_date statistic_date,
                           to_date(hours_add(hu.create_time, 8)) AS reg_date,
                           COALESCE(hu.country_code, '') country_code,
                           hu.platform  as platform
                   FROM (
    select
                                DISTINCT(event_id) as id,
                                        get_json_double(event_extra, 'ecpm') as dollar,
                                        get_json_string(event_extra, 'ad_unit_id') as ad_unit_id,
                                        day statistic_date,
                                        uid
                            from src.src_app_event_all
                            where event_name = 'ad_impressions'
                              AND day = '${date_var}'
                              AND get_json_double(event_extra, 'ecpm') > 0
                        ) hel
                            LEFT JOIN (
              select id uid,
                              platform ,
                              ifnull(user_id,0) user_code,
                              create_time,
                              country_code
                       from ods.ods_bs_user
                   ) hu ON hel.uid = hu.user_code
               ) tb
          GROUP BY tb.statistic_date,
                   tb.country_code,
                   tb.platform,
                   tb.ad_unit_id) t1
             full join
         (select t1.country_code as country_code,
                 t1.ad_unit_id as ad_unit_id,
                 estimatedEarnings,
                 all_ad_income
          from
              (SELECT
                   tb.statistic_date as dt,
                   tb.country_code,
                   SUM(tb.dollar) all_ad_income,
                   tb.ad_unit_id as ad_unit_id
               FROM (
                        SELECT  hu.uid as user_id,hel.dollar as dollar,hel.ad_unit_id as ad_unit_id,hel.statistic_date statistic_date,to_date(hours_add(hu.create_time, 8))  AS reg_date,
                                COALESCE(hu.country_code, '') country_code
                        FROM (
                                 select
                                     DISTINCT(event_id) as id,get_json_double(event_extra, '$.ecpm') as dollar,get_json_string(event_extra, '$.ad_unit_id') as ad_unit_id,day statistic_date,uid
                                 from src.src_app_event_all
                                 where event_name = 'ad_impressions'
                                   AND day = '${date_var}'
                                   AND get_json_double(event_extra, '$.ecpm') > 0
                             ) hel
                                 LEFT JOIN (
                            select id uid,platform ,ifnull(user_id,0) user_code,create_time,country_code
                            from ods.ods_bs_user
                        ) hu ON hel.uid = hu.user_code) tb
               GROUP BY tb.statistic_date,
                        tb.country_code,
                        tb.ad_unit_id) t1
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
         on t1.country_code = t2.country_code and t1.ad_unit_id = t2.ad_unit_id) t7
group by platform,dt,country_code;
