insert overwrite ads.ads_inte_user_active_retention_1d_mid2 partition (dt='${date_var}')
with a1 as (
    select a.dt active_dt,
        datediff(b.dt,a.dt)as retention_day,
        if(a.country_code is null or trim(a.country_code) = '', 'other', a.country_code) as country_code,
        ifnull(a.platform,0) as platform,
        if(a.app_language is null or trim(a.app_language) = '', 'other', a.app_language) as app_language,
        if(a.app_version is null or trim(a.app_version) = '', 'other', a.app_version) as app_version,
        if(a.campaign_id is null or trim(a.campaign_id) = '', 'other', a.campaign_id) as campaign_id,
        if(a.campaign_name is null or trim(a.campaign_name) = '', 'other', a.campaign_name) as campaign_name,
        if(a.short_play_code is null or trim(a.short_play_code) = '', 'other', a.short_play_code) as short_play_code,
        if(a.short_play_name is null or trim(a.short_play_name) = '', 'other', a.short_play_name) as short_play_name,
        if(a.channel is null or trim(a.channel) = '', 'other', a.channel) as channel,
        if(a.invest is null or trim(a.invest) = '', 'other', a.invest) as invest,
        if(a.optimizer is null or trim(a.optimizer) = '', 'other', a.optimizer) as optimizer,
        if(a.optimizer_group_id is null or trim(a.optimizer_group_id) = '', -1, a.optimizer_group_id) as optimizer_set_id,
        bitmap_agg(a.user_id) as active_user_unt,
        bitmap_agg(b.user_id) as retention_user_unt
    from ads.ads_inte_user_active_retention_1d_mid1 a
    left join (
        select dt,user_id
        from dwm.dwm_user_wide_active_1d
        where dt='${date_var}' and event_name in('app_start','app_launch','interactive')
        group by 1,2
        )b on a.user_id=b.user_id
    where a.dt>=date_sub('${date_var}',interval 180 day) and a.dt<date_add('${date_var}',interval 1 day)
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14
)
select '${date_var}' as dt,
       a1.active_dt,
       md5(concat_ws('_',a1.retention_day,a1.country_code,a1.platform,a1.app_language,a1.app_version,a1.campaign_id,a1.campaign_name,
       a1.short_play_code,a1.short_play_name,a1.channel,a1.invest,a1.optimizer,a1.optimizer_set_id)) as md5_key,
       a1.retention_day,a1.country_code,a1.platform,a1.app_language,a1.app_version,a1.campaign_id,a1.campaign_name,
       a1.short_play_code,a1.short_play_name,a1.channel,a1.invest,a1.optimizer,a1.optimizer_set_id,
       a2.active_user_unt,
       a1.retention_user_unt,
       now() as etl_tm
from a1
left join(
    select active_dt,country_code,platform,app_language,app_version,campaign_id,campaign_name,short_play_code,short_play_name,
           channel,invest,optimizer,optimizer_set_id,
           bitmap_union(active_user_unt) as active_user_unt
    from a1
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13
)a2
on a1.active_dt=a2.active_dt and
   a1.country_code=a2.country_code and
   a1.platform=a2.platform and
   a1.app_language=a2.app_language and
   a1.app_version=a2.app_version and
   a1.campaign_id=a2.campaign_id and
   a1.campaign_name=a2.campaign_name and
   a1.short_play_code=a2.short_play_code and
   a1.short_play_name=a2.short_play_name and
   a1.channel=a2.channel and
   a1.invest=a2.invest and
   a1.optimizer=a2.optimizer and
   a1.optimizer_set_id=a2.optimizer_set_id;