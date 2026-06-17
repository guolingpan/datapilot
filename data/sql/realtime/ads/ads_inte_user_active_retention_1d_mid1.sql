insert overwrite ads.ads_inte_user_active_retention_1d_mid1 partition (dt='${date_var}')
select a.dt,md5(concat_ws('_', b.country_code,b.platform, a.app_language, a.app_version,b.campaign_id,b.campaign_name,b.short_play_code,b.short_play_name,
       b.channel,b.invest,b.optimizer,b.optimizer_group_id,a.user_id)) as md5_key,
       b.country_code,b.platform, a.app_language, a.app_version,b.campaign_id,b.campaign_name,b.short_play_code,b.short_play_name,
       b.channel,b.invest,b.optimizer,b.optimizer_group_id,a.user_id,now() as etl_tm
from(
    select dt,user_id,app_language,app_version,
           row_number() over(partition by dt,user_id order by lst_tm desc,concat(app_version,app_language) desc) rn
    from dwm.dwm_user_wide_active_1d
    where dt='${date_var}' and event_name in('app_start','app_launch','interactive')
)a
left join (
    select dt,user_id,country_code,platform,campaign_id,campaign_name,short_play_code,short_play_name,
           channel,invest,optimizer,optimizer_group_id
    from(
    select dt,coalesce(user_id,match_id) as user_id,country_code,platform,campaign_id,campaign_name,
           short_play_code,short_play_name,channel,invest,optimizer,optimizer_group_id,
           row_number() over(partition by coalesce(user_id,match_id) order by dt desc) rn
    from ads.ads_wide_user_create_v3_1d where dt<='${date_var}'
    )t1
    where rn=1
)b on a.user_id=b.user_id
where rn=1;