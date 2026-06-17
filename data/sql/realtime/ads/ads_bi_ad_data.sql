insert overwrite ads.ads_bi_ad_data partition (dt='${date_var}')
with dimension as (
    select a.dt as dt,
           user_id,
        if(a.country_code is null or trim(a.country_code) = '', 'other', a.country_code) as country_code,
        ifnull(a.platform,0) as platform,
        case when a.platform=1 and split(a.os_version,'\.')[1] is not null then concat('Android',' ',split(a.os_version,'\.')[1])
             when a.platform=2 and split(a.os_version,'\.')[1] is not null then concat('iOS',' ',split(a.os_version,'\.')[1])
             else 'other' end as os_version,
        if(a.app_language is null or trim(a.app_language) = '', 'other', a.app_language) as app_language,
        if(a.app_version is null or trim(a.app_version) = '', 'other', a.app_version) as app_version,
        if(a.channel is null or trim(a.channel) = '', 'other', a.channel) as channel,
        case when (a.reg_days = 0) then 'D0' when (a.reg_days >= 1 and a.reg_days <= 7) then 'D1-D7' else 'D8+' end as user_type,
        if(a.short_play_code is null or trim(a.short_play_code) = '', 'other', a.short_play_code) as short_play_code,
        if(a.short_play_name is null or trim(a.short_play_name) = '', 'other', a.short_play_name) as short_play_name,
        if(a.campaign_id is null or trim(a.campaign_id) = '', 'other', a.campaign_id) as campaign_id,
        if(a.campaign_name is null or trim(a.campaign_name) = '', 'other', a.campaign_name) as campaign_name,
        if(a.optimizer_group_id is null or trim(a.optimizer_group_id) = '', -1, a.optimizer_group_id) as optimizer_set_id,
        if(a.optimizer_group_name is null or trim(a.optimizer_group_name) = '', 'other', a.optimizer_group_name) as optimizer_group_name,
        if(a.optimizer is null or trim(a.optimizer) = '', 'other', a.optimizer) as optimizer,
        if(a.invest is null or trim(a.invest) = '', 'other', a.invest) as invest
    from(
        select dt,coalesce(user_id,match_id) as user_id,datediff('${date_var}',reg_tm) as reg_days,country_code,platform,os_version,app_language,app_version,campaign_id,
               campaign_name,short_play_code,short_play_name,channel,invest,optimizer,optimizer_group_id,optimizer_group_name,
               row_number() over(partition by coalesce(user_id,match_id) order by dt) rn
        from ads.ads_wide_user_create_v3_1d
        where dt<='${date_var}'
    )a
    where rn =1
),active as(
    select dt,user_id
    from dwm.dwm_user_wide_active_1d
    where dt='${date_var}' and event_name in('app_start','app_launch','interactive')
    group by 1,2
),ad as (
    select dt,user_id,
           case when ad_placement in('app_open') then '开屏广告'
                when ad_placement in ('ads_unlock','daily_reward','check_in_double','continuous_ad_pop','continuous_ad_retention_pop','ads_retention_popup','unlock_choose_popup') then '激励广告'
                when ad_placement in ('exit_immersion_page','immersion_unlock_int','immersion_free_int') then '插页广告'
                when ad_placement in ('home_feed','list_feed','shorts_native') then '原生广告'
                else 'other'
           end as ad_placement_type,
           ad_placement,
           sum(ecpm) as ecpm,sum(impressions_cnt) as impressions_cnt,sum(show_cnt) as show_cnt
    from(
        select dt, user_id, lower(ad_placement) as ad_placement, ecpm,0 as impressions_cnt,0 as show_cnt
        from dwm.dwm_ad_user_ad_revenue_1d
        where dt = '${date_var}'
        union all
        select dt, user_id, lower(ad_placement) as ad_placement, 0 as ecpm,show_cnt as impressions_cnt,0 as show_cnt
        from dwm.dwm_ad_user_ad_real_impressions_1d
        where dt = '${date_var}'
        union all
        select dt,user_id,lower(ad_placement) as ad_placement,0 as ecpm,0 as impressions_cnt,show_cnt
        from dwm.dwm_ad_user_ad_placement_show_1d
        where dt='${date_var}'
    )a
    group by 1, 2, 3,4
)
select '${date_var}' as dt,
       md5(concat_ws('_',country_code,platform,os_version,app_language,app_version,channel,user_type,short_play_code,
           short_play_name,campaign_id,campaign_name,optimizer_set_id,optimizer_group_name,optimizer,invest,ad.ad_placement_type,
           ad.ad_placement)) as md5_key,
       country_code,
       platform,
       os_version,
       app_language,
       app_version,
       channel,
       user_type,
       short_play_code,
       short_play_name,
       campaign_id,
       campaign_name,
       optimizer_set_id,
       optimizer_group_name,
       optimizer,
       invest,
       ad.ad_placement_type,
       ad.ad_placement,
       bitmap_agg(active.user_id) as dau,
       sum(ad.ecpm) as ecpm,
       sum(ad.impressions_cnt) as impressions_cnt,
       bitmap_agg(if(ad.impressions_cnt>0,ad.user_id,null)) as impressions_unt,
       sum(show_cnt) as show_cnt,
       bitmap_agg(if(ad.show_cnt>0,ad.user_id,null)) as show_unt,
       now() as etl_tm
from dimension
left join active on dimension.user_id=active.user_id
left join ad on dimension.user_id=ad.user_id
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19;