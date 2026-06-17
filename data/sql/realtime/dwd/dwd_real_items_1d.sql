


--  drop table if exists dwd.dwd_real_items_1d;
--  CREATE TABLE dwd.dwd_real_items_1d (
--    ad_unit_id string,
--    dt date,
--    country_code string,
--    real_items DECIMAL(20,5)
--  )
--  PARTITION BY date_trunc('day', dt)
--  DISTRIBUTED BY HASH (country_code)
--  PROPERTIES (
--      "enable_persistent_index" = "true"
--  );






INSERT overwrite dwd.dwd_real_items_1d PARTITION(dt='${date_var}')
select t1.ad_unit_id as ad_unit_id,
       '${date_var}' as dt,
       t1.country_code as country_code,
       COALESCE(estimatedEarnings/invest_ad_income,1) as real_items
from
    (SELECT
         sum(hel.dollar) as invest_ad_income,
         hel.ad_unit_id as ad_unit_id,
         COALESCE(hu.country_code, '') country_code
     FROM
         (
             select
                 DISTINCT(event_id) as id,
                         get_json_double(event_extra, 'ecpm') as dollar,
                         get_json_string(event_extra, 'ad_unit_id') as ad_unit_id,
                         uid
             from
                 src.src_app_event_all  final
             where
                 event_name = 'ad_impressions'
               AND day =  '${date_var}'
               AND get_json_double(event_extra, 'ecpm') > 0
         ) hel
             LEFT JOIN (
             select
                 id uid,
                 ifnull(user_id,0) user_id,
                 country_code
             from
                 ods.ods_bs_user final
         ) hu ON
             hel.uid = hu.user_id
     GROUP BY
         hu.country_code,
         hel.ad_unit_id) t1
        join
    (select
         sum(ifnull(estimated_earnings,0)) estimatedEarnings,
         country,
         ad_unit
     from ods.ods_mg_admob_income
     where stat_date = '${date_var}'
     group by country,
              ad_unit) t2
    on t1.country_code = t2.country and t1.ad_unit_id = t2.ad_unit
