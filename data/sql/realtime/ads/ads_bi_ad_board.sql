insert overwrite ads.ads_bi_ad_board partition (dt='${date_var}')
with dimension as (
    select a.dt                                                                                                  as dt,
           user_id,
        if(a.country_code is null or trim(a.country_code) = '', 'other', a.country_code)                         as country_code,
        ifnull(a.platform,0)                                                                                     as platform,
        case when a.platform=1 and split(a.os_version,'\.')[1] is not null then concat('Android',' ',split(a.os_version,'\.')[1])
             when a.platform=2 and split(a.os_version,'\.')[1] is not null then concat('iOS',' ',split(a.os_version,'\.')[1])
             else 'other' end                                                                                    as os_version,
        if(a.app_language is null or trim(a.app_language) = '', 'other', a.app_language)                         as app_language,
        if(a.app_version is null or trim(a.app_version) = '', 'other', a.app_version)                            as app_version,
        if(a.channel is null or trim(a.channel) = '', 'other', a.channel)                                        as channel,
        if((a.reg_days = 0), 0, 1)                                                                               as user_type,
        if(a.short_play_code is null or trim(a.short_play_code) = '', 'other', a.short_play_code)                as short_play_code,
        if(a.short_play_name is null or trim(a.short_play_name) = '', 'other', a.short_play_name)                as short_play_name,
        if(a.campaign_id is null or trim(a.campaign_id) = '', 'other', a.campaign_id)                            as campaign_id,
        if(a.campaign_name is null or trim(a.campaign_name) = '', 'other', a.campaign_name)                      as campaign_name,
        if(a.optimizer_group_id is null or trim(a.optimizer_group_id) = '', -1, a.optimizer_group_id)            as optimizer_set_id,
        if(a.optimizer_group_name is null or trim(a.optimizer_group_name) = '', 'other', a.optimizer_group_name) as optimizer_group_name,
        if(a.optimizer is null or trim(a.optimizer) = '', 'other', a.optimizer)                                  as optimizer,
        if(a.invest is null or trim(a.invest) = '', 'other', a.invest)                                           as invest
    from(
        select dt,coalesce(user_id,match_id) as user_id,datediff('${date_var}',reg_tm) as reg_days,country_code,platform,os_version,app_language,app_version,campaign_id,
               campaign_name,short_play_code,short_play_name,channel,invest,optimizer,optimizer_group_id,optimizer_group_name,
               row_number() over(partition by coalesce(user_id,match_id) order by dt) rn
        from ads.ads_wide_user_create_v3_1d
        where dt<='${date_var}'
    )a
    where rn =1
	
),active as(
    select dt,user_id,app_language,app_version
    from dwm.dwm_user_wide_active_1d
    where dt='${date_var}' and event_name in('app_start','app_launch','interactive')
    group by 1,2,3,4
),ad as (
    select dt,user_id,
           case when ad_placement in('app_open') then '开屏广告'
                when ad_placement in ('ads_unlock','daily_reward','check_in_double','continuous_ad_pop','continuous_ad_retention_pop','ads_retention_popup','unlock_choose_popup') then '激励广告'
                when ad_placement in ('exit_immersion_page','immersion_unlock_int','immersion_free_int') then '插页广告'
                when ad_placement in ('home_feed','list_feed','shorts_native') then '原生广告'
                else 'other'
           end as ad_placement_type,
           ad_placement,
           sum(ecpm) as ecpm,sum(impressions_cnt) as impressions_cnt,sum(impressions_cnt2) as impressions_cnt2,sum(show_cnt) as show_cnt
    from(
        select dt, user_id, lower(ad_placement) as ad_placement, ecpm,0 as impressions_cnt,0 as impressions_cnt2,0 as show_cnt
        from (
            select rev.dt,rev.country_code,rev.ad_unit_id,rev.user_id,rev.ad_placement,ifnull(rev.ecpm * fix.rate,rev.ecpm) as ecpm
            from dwm.dwm_ad_user_ad_revenue_1d rev
            left join dim.dim_admob_amt_fix_rate_info fix
                on rev.dt = fix.dt and  ifnull(rev.country_code,'') = ifnull(fix.country_code,'') and ifnull(rev.ad_unit_id,'') = ifnull(fix.ad_unit,'')
            where rev.dt = '${date_var}' and rev.ecpm>0
        )r1
        union all
        select dt, user_id, lower(ad_placement) as ad_placement, 0 as ecpm,show_cnt as impressions_cnt,0 as impressions_cnt2,0 as show_cnt
        from dwm.dwm_ad_user_ad_real_impressions_1d
        where dt = '${date_var}'
        union all
        select dt, user_id, lower(ad_placement) as ad_placement, 0 as ecpm,0 as impressions_cnt,show_cnt as impressions_cnt2,0 as show_cnt
        from dwm.dwm_ad_user_ad_impressions_1d
        where dt = '${date_var}'
        union all
        select dt,user_id,lower(ad_placement) as ad_placement,0 as ecpm,0 as impressions_cnt,0 as impressions_cnt2,show_cnt
        from dwm.dwm_ad_user_ad_placement_show_1d
        where dt='${date_var}'
    )a
    group by 1, 2, 3,4
)
,


 dimension_v3 as (
    select a.dt                                                                                                  as dt,
           user_id,
        if(a.country_code is null or trim(a.country_code) = '', 'other', a.country_code)                         as country_code,
        ifnull(a.platform,0)                                                                                     as platform,
        case when a.platform=1 and split(a.os_version,'\.')[1] is not null then concat('Android',' ',split(a.os_version,'\.')[1])
             when a.platform=2 and split(a.os_version,'\.')[1] is not null then concat('iOS',' ',split(a.os_version,'\.')[1])
             else 'other' end                                                                                    as os_version,
        if(a.app_language is null or trim(a.app_language) = '', 'other', a.app_language)                         as app_language,
        if(a.app_version is null or trim(a.app_version) = '', 'other', a.app_version)                            as app_version,
        if(a.channel is null or trim(a.channel) = '', 'other', a.channel)                                        as channel,
        if((a.reg_days = 0), 0, 1)                                                                               as user_type,
        if(a.short_play_code is null or trim(a.short_play_code) = '', 'other', a.short_play_code)                as short_play_code,
        if(a.short_play_name is null or trim(a.short_play_name) = '', 'other', a.short_play_name)                as short_play_name,
        if(a.campaign_id is null or trim(a.campaign_id) = '', 'other', a.campaign_id)                            as campaign_id,
        if(a.campaign_name is null or trim(a.campaign_name) = '', 'other', a.campaign_name)                      as campaign_name,
        if(a.optimizer_group_id is null or trim(a.optimizer_group_id) = '', -1, a.optimizer_group_id)            as optimizer_set_id,
        if(a.optimizer_group_name is null or trim(a.optimizer_group_name) = '', 'other', a.optimizer_group_name) as optimizer_group_name,
        if(a.optimizer is null or trim(a.optimizer) = '', 'other', a.optimizer)                                  as optimizer,
        if(a.invest is null or trim(a.invest) = '', 'other', a.invest)                                           as invest
    from(         -- -----------reg_days 修改user_type 口径与 ads_bi_core_data_base_1d 表的user_type 一致 ----------------
        select dt,coalesce(user_id,match_id) as user_id,datediff('${date_var}',dt) as reg_days,country_code,platform,os_version,app_language,app_version,campaign_id,
               campaign_name,short_play_code,short_play_name,channel,invest,optimizer,optimizer_group_id,optimizer_group_name,
               row_number() over(partition by coalesce(user_id,match_id) order by dt desc ) rn
        from ads.ads_wide_user_create_v3_1d
        where dt<='${date_var}'
    )a
    where rn =1
	
),




ad_v3 as (
    select dt,user_id,app_language,app_version,
           case when ad_placement in('app_open') then '开屏广告'
                when ad_placement in ('ads_unlock','daily_reward','check_in_double','continuous_ad_pop','continuous_ad_retention_pop','ads_retention_popup','unlock_choose_popup') then '激励广告'
                when ad_placement in ('exit_immersion_page','immersion_unlock_int','immersion_free_int') then '插页广告'
                when ad_placement in ('home_feed','list_feed','shorts_native') then '原生广告'
                else 'other'
           end as ad_placement_type,
           ad_placement,
           sum(ecpm) as ecpm,sum(impressions_cnt) as impressions_cnt,sum(impressions_cnt2) as impressions_cnt2,sum(show_cnt) as show_cnt
    from(
        select dt, user_id, app_language,app_version,lower(ad_placement) as ad_placement, ecpm,0 as impressions_cnt,0 as impressions_cnt2,0 as show_cnt
        from (
            select rev.dt,rev.country_code,rev.ad_unit_id,rev.user_id,rev.ad_placement,ifnull(rev.ecpm * fix.rate,rev.ecpm) as ecpm ,rev.app_language,rev.app_version
            from dwm.dwm_ad_user_ad_revenue_1d rev
            left join dim.dim_admob_amt_fix_rate_info fix
                on rev.dt = fix.dt and  ifnull(rev.country_code,'') = ifnull(fix.country_code,'') and ifnull(rev.ad_unit_id,'') = ifnull(fix.ad_unit,'')
            where rev.dt = '${date_var}' and rev.ecpm>0
        )r1
        union all
        select dt, user_id,app_language,app_version, lower(ad_placement) as ad_placement, 0 as ecpm,show_cnt as impressions_cnt,0 as impressions_cnt2,0 as show_cnt
        from dwm.dwm_ad_user_ad_real_impressions_1d
        where dt = '${date_var}'
        union all
        select dt, user_id,app_language,app_version, lower(ad_placement) as ad_placement, 0 as ecpm,0 as impressions_cnt,show_cnt as impressions_cnt2,0 as show_cnt
        from dwm.dwm_ad_user_ad_impressions_1d
        where dt = '${date_var}'
        union all
        select dt,user_id,app_language,app_version,lower(ad_placement) as ad_placement,0 as ecpm,0 as impressions_cnt,0 as impressions_cnt2,show_cnt
        from dwm.dwm_ad_user_ad_placement_show_1d
        where dt='${date_var}'
    )a
    group by 1, 2, 3,4,5,6
)



select t1.dt,
       md5(concat_ws('_',acc.user_type,acc.country_code,acc.platform,acc.app_language,acc.app_version,t1.ad_placement_type,t1.ad_placement,'V2')) as md5_key,
       acc.user_type,
       acc.country_code,
       acc.platform,
       acc.app_language,
       acc.app_version,
       t1.ad_placement_type,
       t1.ad_placement,
	   'V2' as flag,
       bitmap_agg(if(t1.is_active=1,t1.user_id,null)) as dau,
       sum(t1.ecpm) as ecpm,
       sum(t1.impressions_cnt) as impressions_cnt,
       bitmap_agg(if(t1.impressions_cnt>0,t1.user_id,null)) as impressions_unt,
       sum(t1.impressions_cnt2) as impressions_cnt2,
       bitmap_agg(if(t1.impressions_cnt2>0,t1.user_id,null)) as impressions_unt2,
       sum(show_cnt) as show_cnt,
       bitmap_agg(if(t1.show_cnt>0,t1.user_id,null)) as show_unt,
       now() as etl_tm
from(
    select coalesce(a.dt,b.dt) as dt,coalesce(a.user_id,b.user_id) as user_id,b.ad_placement_type,b.ad_placement,
           max(if(a.user_id is not null ,1,0)) as is_active,
           sum(b.ecpm) ecpm,sum(b.impressions_cnt) as impressions_cnt,sum(b.impressions_cnt2) as impressions_cnt2,sum(b.show_cnt) as show_cnt
    from  
   ( select dt,user_id from active group by 1,2 ) a --  去重--------------
    full join ad b on a.dt=b.dt and a.user_id=b.user_id
    group by 1,2,3,4
)t1
left join dimension acc on t1.user_id=acc.user_id
group by 1,2,3,4,5,6,7,8,9,10

union all 
 
select t1.dt,
       md5(concat_ws('_',acc.user_type,acc.country_code,acc.platform,t1.app_language,t1.app_version,t1.ad_placement_type,t1.ad_placement,'V3')) as md5_key,
       acc.user_type,
       acc.country_code,
       acc.platform,
       t1.app_language,
       t1.app_version,
       t1.ad_placement_type,
       t1.ad_placement,
	   'V3' as flag,
       bitmap_agg(if(t1.is_active=1,t1.user_id,null)) as dau,
       sum(t1.ecpm) as ecpm,
       sum(t1.impressions_cnt) as impressions_cnt,
       bitmap_agg(if(t1.impressions_cnt>0,t1.user_id,null)) as impressions_unt,
       sum(t1.impressions_cnt2) as impressions_cnt2,
       bitmap_agg(if(t1.impressions_cnt2>0,t1.user_id,null)) as impressions_unt2,
       sum(show_cnt) as show_cnt,
       bitmap_agg(if(t1.show_cnt>0,t1.user_id,null)) as show_unt,
       now() as etl_tm
from(
    select coalesce(a.dt,b.dt) as dt,coalesce(a.user_id,b.user_id) as user_id,
	       coalesce(a.app_language,b.app_language) as app_language, 
          coalesce(a.app_version,b.app_version) as  app_version,
	       b.ad_placement_type,b.ad_placement,
           max(if(a.user_id is not null ,1,0)) as is_active,
           sum(b.ecpm) ecpm,sum(b.impressions_cnt) as impressions_cnt,sum(b.impressions_cnt2) as impressions_cnt2,sum(b.show_cnt) as show_cnt
    from active a
    full join ad_v3 b on a.dt=b.dt and a.user_id=b.user_id and a.app_language=b.app_language  and a.app_version=b.app_version
    group by 1,2,3,4,5,6
)t1
left join dimension_v3 acc on t1.user_id=acc.user_id
group by 1,2,3,4,5,6,7,8,9,10 ;