


-- drop table if exists dwd.dwd_iaa_income_1d;
-- CREATE TABLE dwd.dwd_iaa_income_1d (
--   short_play_id string,
--   dt date,
--   iaa_income_natural DECIMAL(20,5),
--   iaa_income_other DECIMAL(20,5)
-- )
--     PARTITION BY date_trunc('day', dt)
-- PROPERTIES (
--     "enable_persistent_index" = "true"
-- );




INSERT overwrite dwd.dwd_iaa_income_1d PARTITION(dt='${date_var}')
select t1.short_play_id,t1.dt,sum(t1.iaa_income_natural* ifnull(t2.real_items,1)) as iaa_income_natural,
       sum(t1.iaa_income_other* ifnull(t2.real_items,1)) as iaa_income_other from
    (SELECT
         sum(if(vam.campaign_id is null or vam.campaign_id = '', hel.dollar, 0)) as iaa_income_natural,
         sum(if((vam.campaign_id != '' or vam.campaign_id is not null) and (hc.short_play_id is null or hc.short_play_id = 0 or hsp.id is null or hsp.id = 0 or hc.short_play_id != hsp.id), hel.dollar, 0)) as iaa_income_other,
         hel.ad_unit_id as ad_unit_id,'${date_var}' as dt,
         hu.country_code as country_code,
         hsp.id as short_play_id
     FROM
         (
             select
                 DISTINCT(event_id) as id,
                         get_json_double(event_extra, 'ecpm') as dollar,
                         get_json_string(event_extra, 'ad_unit_id') as ad_unit_id,
                         get_json_string(event_extra, 'reel_id') as short_play_code,
                         uid
             from
                 src.src_app_event_all  final
             where
                 event_name = 'ad_impressions'
               AND day = '${date_var}'
               AND get_json_double(event_extra, 'ecpm') > 0
         ) hel
             LEFT JOIN (
             select
                 ifnull(user_id,0) user_id,
                 country_code
             from
                 ods.ods_bs_user final
         ) hu ON
             hel.uid = hu.user_id
             LEFT JOIN (
             select
                 user_id,
                 campaign_id
             from
                 ods.ods_bs_ad_match
             where
                 is_stat_report = 1
         ) vam ON
             hu.user_id = vam.user_id
             LEFT JOIN ods.ods_mg_campaign hc on
             vam.campaign_id = hc.campaign_id
             LEFT JOIN ods.ods_mg_short_play hsp on hsp.short_play_code = hel.short_play_code
     GROUP BY
         hu.country_code,
         hsp.id,
         hel.ad_unit_id) t1
        left join
    dwd.dwd_real_items_1d t2
    on t1.country_code = t2.country_code and t1.ad_unit_id = t2.ad_unit_id and t1.dt = t2.dt
group by t1.short_play_id,t1.dt