
/*
 drop table if exists dwd.dwd_ad_revenue_1d;
CREATE TABLE dwd.dwd_ad_revenue_1d (
  campaign_id string,
  dt date,
  country_code string,
  all_ad_income DECIMAL(20,5),
  user_ad_count int,
  new_ad_income DECIMAL(20,5),
  new_user_ad_count int,
  all_ad_income_fix DECIMAL(20,5),
  new_ad_income_fix DECIMAL(20,5)
)
    PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`country_code`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
*/



INSERT OVERWRITE dwd.dwd_ad_revenue_1d PARTITION(dt='${date_var}')
select campaign_id,dt,country_code,
       sum(all_ad_income),sum(user_ad_count),sum(new_ad_income),sum(new_user_ad_count),sum(all_ad_income_fix),sum(new_ad_income_fix)
from
    (select t1.campaign_id as campaign_id,t1.dt as dt,t1.country_code as country_code,t1.ad_unit_id as ad_unit_id,t1.all_ad_income as all_ad_income,
            t1.user_ad_count as user_ad_count,t1.new_ad_income as new_ad_income,t1.new_user_ad_count as new_user_ad_count,t1.all_ad_income*COALESCE(t2.estimatedEarnings/t2.all_ad_income,1) as all_ad_income_fix,
            t1.new_ad_income*COALESCE(t2.estimatedEarnings/t2.all_ad_income,1) as new_ad_income_fix
     from
         (SELECT
              tb.statistic_date as dt,
              tb.campaign_id  as campaign_id,
              tb.country_code as country_code,
              SUM(tb.dollar) all_ad_income,
              count(distinct tb.user_id) as user_ad_count,
              SUM(if(tb.reg_date = tb.statistic_date,tb.dollar,0)) new_ad_income,
              count(distinct case when tb.reg_date = tb.statistic_date then tb.user_id else null end) as new_user_ad_count,
              tb.ad_unit_id as ad_unit_id
          FROM (
                   SELECT  hu.uid as user_id,hel.dollar as dollar,hel.ad_unit_id as ad_unit_id,hel.statistic_date statistic_date,
                           to_date(hours_add(hu.create_time, 8)) AS reg_date,COALESCE(hu.country_code, '') country_code,COALESCE(vam.campaign_id, '') campaign_id
                   FROM (
                            select
                                DISTINCT(event_id) as id,get_json_double(event_extra, '$.ecpm') as dollar,get_json_string(event_extra, '$.ad_unit_id') as ad_unit_id,
                                        day statistic_date,uid
                            from src.src_app_event_all final
                            where event_name = 'ad_impressions' AND day = '${date_var}' AND get_json_double(event_extra, '$.ecpm') > 0
                        ) hel
                            LEFT JOIN (
                       select user_id uid,
                              short_play_id ,ifnull(user_id,0) user_code,create_time,country_code
                       from ods.ods_bs_user final
                   ) hu ON hel.uid = hu.user_code
                            LEFT JOIN (
                       select user_id,campaign_id
                       from ods.ods_bs_ad_match  where is_stat_report = 1
                   ) vam ON hu.uid = vam.user_id
               ) tb
          GROUP BY tb.statistic_date,
                   tb.country_code,
                   tb.campaign_id,
                   tb.ad_unit_id) t1
             left join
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
                        SELECT  hu.uid as user_id,hel.dollar as dollar,hel.ad_unit_id as ad_unit_id,hel.statistic_date statistic_date,to_date(hours_add(hu.create_time, 8)) AS reg_date,
                                COALESCE(hu.country_code, '') country_code
                        FROM (
                                 select
                                     DISTINCT(event_id) as id,get_json_double(event_extra, '$.ecpm') as dollar,get_json_string(event_extra, '$.ad_unit_id') as ad_unit_id,day statistic_date,uid
                                 from src.src_app_event_all final
                                 where event_name = 'ad_impressions'
                                   AND day = '${date_var}'
                                   AND get_json_double(event_extra, '$.ecpm') > 0
                             ) hel
                                 LEFT JOIN (
                            select user_id uid,short_play_id ,ifnull(user_id,0) user_code,create_time,country_code
                            from ods.ods_bs_user final
                        ) hu ON hel.uid = hu.user_code
                                 LEFT JOIN (
                            select user_id, campaign_id from ods.ods_bs_ad_match  where is_stat_report = 1) vam ON hu.uid = vam.user_id
                    ) tb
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
group by campaign_id,dt,country_code;