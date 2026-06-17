insert overwrite dwm.dwm_ad_user_ad_impressions_1d partition (dt='${date_var}')
with a as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,
               row_number() over(partition by dt,event_id,event_name order by server_time desc) rn
        from dwd.dwd_flow_app_event_all_view
        where dt='${date_var}'and event_name='ad_impressions' and user_id is not null
    ) a1
    where rn=1
)
select dt,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,type,ad_placement,ad_unit_id,
           ad_unit_name,short_play_code,episode,ad_platform,ad_mediation_name,lock_begin,ab_test_id,level_type,level_num,
           currencyCode,reg_tm,reg_days,reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,ad_match_id,campaign_id)) as md5_key,
       platform,os_version,sys_language,app_language,country_code,app_version,type,ad_placement,ad_unit_id,ad_unit_name,
       short_play_code,episode,ad_platform,ad_mediation_name,lock_begin,ab_test_id,level_type,level_num,currencyCode,
       reg_tm,reg_days,reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,ad_match_id,campaign_id,ad_id,
       impressions_cnt,
       ecpm,
       impressions_duration,
       fst_tm,
       lst_tm,
       now() as etl_tm --  清洗时间
from(
    select a.dt,a.user_id,a.platform,a.os_version,a.sys_language,a.app_language,
           a.country_code,a.app_version,
           get_json_object(event_extra,'$.type') as type,
           get_json_object(event_extra,'$.ad_placement') as ad_placement,
           get_json_object(event_extra,'$.ad_unit_id') as ad_unit_id,
           get_json_object(event_extra,'$.ad_unit_name') as ad_unit_name,
           get_json_object(event_extra,'$.reel_id') as short_play_code,
           get_json_object(event_extra,'$.episode') as episode,
           get_json_object(event_extra,'$.ad_platform') as ad_platform,
           get_json_object(event_extra,'$.ad_mediation_name') as ad_mediation_name,
           get_json_object(event_extra,'$.lock_begin') as lock_begin,
           get_json_object(event_extra,'$.ab_test_id') as ab_test_id,
           get_json_object(event_extra,'$.level_type') as level_type,
           get_json_object(event_extra,'$.level') as level_num,
           get_json_object(event_extra,'$.currencyCode') as currencyCode,
           b.create_time as reg_tm,
           datediff(a.dt,b.create_time) as reg_days,
           b.device_id as reg_device_id,
           b.country_code as reg_country_code,
           b.platform as reg_platform,
           b.short_play_id as fst_unlock_sp_id,
           adm.campaign_id,
           adm.id as ad_match_id,
           adm.ad_id as ad_id,
           count(1) as  impressions_cnt,-- 展示次数
           sum(cast(get_json_object(event_extra,'$.ecpm') as decimal(32,12))) as  ecpm,
           sum(get_json_object(event_extra,'$.impressions_duration')) as  impressions_duration,
           min(server_time) as fst_tm , --  当天首次展示时间
           max(server_time) as lst_tm   -- 当天末次展示时间
    from a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
    left join  (-- 具体匹配
        select id, user_id, campaign_id,ad_id, create_time, create_time2
        from(
            select id, user_id, campaign_id,ad_id, create_time,lead(create_time,1,'9999-12-31 23:59:59') over(partition by user_id order by create_time)  create_time2
            from dwd.dwd_ad_bs_ad_match_view
            where  is_valid_report_v3 = 1 and trim(campaign_id) <>  ''
        ) t
    ) adm  on a.user_id = adm.user_id and a.server_time >=adm.create_time and a.server_time <adm.create_time2
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30
)t1;