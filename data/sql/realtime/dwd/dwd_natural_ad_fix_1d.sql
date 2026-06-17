INSERT overwrite dwd.dwd_natural_ad_fix_1d PARTITION(dt='${date_var}')
select t1.short_play_id,t1.dt,t1.platform,t1.country_code,sum(all_ad_income),sum(new_ad_income),
       sum(t1.all_ad_income* ifnull(t2.real_items,1)) as all_ad_income_fix,
       sum(t1.new_ad_income* ifnull(t2.real_items,1)) as new_ad_income_fix
from
    (SELECT
         tb.statistic_date as dt,
         tb.short_play_id  as short_play_id,
         tb.country_code,
         SUM(tb.dollar) all_ad_income,
         SUM(case when tb.reg_date = tb.statistic_date then tb.dollar else 0 end) as new_ad_income,
         tb.ad_unit_id as ad_unit_id,
         tb.platform as platform
     FROM (
              SELECT DISTINCT(hel.event_id) as id, hu.user_id,
                             get_json_double(hel.event_extra, '$.ecpm') as dollar,
                             get_json_string(hel.event_extra, 'ad_unit_id') as ad_unit_id,
                             hel.dt statistic_date,
                             to_date(hours_add(hu.create_time, 8)) AS reg_date,
                             COALESCE(hu.country_code, '') country_code,
                             hu.short_play_id  as short_play_id,
                             hel.campaign_id as campaign_id,
                             if(lower(hel.system_name) = 'android',1,if(lower(hel.system_name) = 'ios',2,0)) platform
              FROM dwd.dwd_app_event_ad_income_1d hel
                       LEFT JOIN (
                  select short_play_id,
                         ifnull(user_id,0) user_id,
                         create_time,
                         country_code
                  from ods.ods_bs_user final
              ) hu ON hel.uid = hu.user_id
              WHERE hel.event_name = 'ad_impressions'
                AND hel.dt = '${date_var}'
                AND get_json_double(hel.event_extra, '$.ecpm') > 0
                AND (hel.campaign_id = '' or hel.campaign_id is null )
          ) tb
     GROUP BY tb.statistic_date,
              tb.country_code,
              tb.short_play_id,
              tb.ad_unit_id,
              tb.platform) t1
        left join
    dwd.dwd_real_items_1d t2
    on t1.country_code = t2.country_code and t1.ad_unit_id = t2.ad_unit_id and t1.dt = t2.dt
group by t1.short_play_id,t1.dt,t1.platform,t1.country_code;