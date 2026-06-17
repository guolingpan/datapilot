insert overwrite ads.ads_user_pay_active_retention_research_1d_mid partition (dt='${date_var}')
with a1 as (
    select a.dt reg_date,
        datediff(b.dt,a.dt)as retention_day,
        if(a.country_code is null or trim(a.country_code) = '', 'other', a.country_code) as country_code,
        ifnull(a.platform,0) as platform,
        case when a.platform=1 and split(a.os_version,'\.')[1] is not null then concat('Android',' ',split(a.os_version,'\.')[1])
             when a.platform=2 and split(a.os_version,'\.')[1] is not null then concat('IOS',' ',split(a.os_version,'\.')[1])
             else 'other' end as os_version,
        if(a.app_language is null or trim(a.app_language) = '', 'other', a.app_language) as app_language,
        if(a.app_version is null or trim(a.app_version) = '', 'other', a.app_version) as app_version,
        if(a.channel is null or trim(a.channel) = '', 'other', a.channel) as channel,
        if(a.short_play_code is null or trim(a.short_play_code) = '', 'other', a.short_play_code) as short_play_code,
        if(a.short_play_name is null or trim(a.short_play_name) = '', 'other', a.short_play_name) as short_play_name,
        if(a.campaign_id is null or trim(a.campaign_id) = '', 'other', a.campaign_id) as campaign_id,
        if(a.campaign_name is null or trim(a.campaign_name) = '', 'other', a.campaign_name) as campaign_name,
        if(a.optimizer is null or trim(a.optimizer) = '', 'other', a.optimizer) as optimizer,
        if(a.optimizer_group_id is null or trim(a.optimizer_group_id) = '', -1, a.optimizer_group_id) as optimizer_set_id,
        if(a.invest is null or trim(a.invest) = '', 'other', a.invest) as invest,
        if(a.is_subscription=1,'Y','N') as is_subscription,
        if(a.is_order=1,'Y','N') as is_inapp,
        bitmap_agg(coalesce(a.user_id,a.match_id)) as new_user_cnt,
        bitmap_agg(b.user_id) as retention_user_cnt
    from ads.ads_wide_user_create_v3_1d a
    join (
        select dt,user_id
        from(
            select dt,user_id
            from dwm.dwm_trade_user_order_research_view
            where dt>=date_sub('${date_var}',interval 365 day) and dt<date_add('${date_var}',interval 1 day) and order_status in (2 ,5)
            union  all
            select dt,user_id
            from dwm.dwm_trade_user_subscribe_1d
            where dt>=date_sub('${date_var}',interval 365 day) and dt<date_add('${date_var}',interval 1 day) and status in (1,2,5)
        )t1
        group by 1,2
    ) pay on a.dt=pay.dt and coalesce(a.user_id,a.match_id)=pay.user_id
    left join (
        select dt,user_id
        from dwm.dwm_user_wide_event_all_1d
        where dt='${date_var}'
        group by 1,2
        )b on coalesce(a.user_id,a.match_id)=b.user_id
    where a.dt>=date_sub('${date_var}',interval 365 day) and a.dt<date_add('${date_var}',interval 1 day)
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17
)
select '${date_var}' as dt,
       a1.reg_date,
       md5(concat_ws('_',a1.retention_day,a1.country_code,a1.platform,a1.os_version,a1.app_language,a1.app_version,a1.channel,a1.short_play_code,a1.
       short_play_name,a1.campaign_id,a1.campaign_name,a1.optimizer,a1.optimizer_set_id,a1.invest,a1.is_subscription,a1.is_inapp)
        ) as md5_key,
       a1.retention_day,a1.country_code,a1.platform,a1.os_version,a1.app_language,a1.app_version,a1.channel,a1.short_play_code,
       a1.short_play_name,a1.campaign_id,a1.campaign_name,a1.optimizer,a1.optimizer_set_id,a1.invest,a1.is_subscription,a1.is_inapp,
       a2.new_user_cnt,
       a1.retention_user_cnt,
       now() as etl_tm
from a1
left join(
    select reg_date,country_code,platform,os_version,app_language,app_version,channel,short_play_code,short_play_name,campaign_id,
           campaign_name,optimizer,optimizer_set_id,invest,is_subscription,is_inapp,
           bitmap_union(new_user_cnt) as new_user_cnt
    from a1
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16
)a2
on a1.reg_date=a2.reg_date and
   a1.country_code=a2.country_code and
   a1.platform=a2.platform and
   a1.os_version=a2.os_version and
   a1.app_language=a2.app_language and
   a1.app_version=a2.app_version and
   a1.channel=a2.channel and
   a1.short_play_code=a2.short_play_code and
   a1.short_play_name=a2.short_play_name and
   a1.campaign_id=a2.campaign_id and
   a1.campaign_name=a2.campaign_name and
   a1.optimizer=a2.optimizer and
   a1.optimizer_set_id=a2.optimizer_set_id and
   a1.invest=a2.invest and
   a1.is_subscription=a2.is_subscription and
   a1.is_inapp=a2.is_inapp;