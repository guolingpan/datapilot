

insert overwrite ads.ads_core_hours_error_campaign_data_1h partition(dt = '${date_var}')
select 
    dt
    ,hours
    ,count(distinct campaign_id)  error_count
    ,group_concat(distinct campaign_id)   error_ids 
    ,now()
from  (
    select 
        dt
        ,hour(create_time) hours
        ,campaign_id
        ,REGEXP_EXTRACT(campaign_name , 'shortid-(\\d+)' , 1) short_play_code
    from  dwd.dwd_ad_bs_ad_match_view
    where dt = '${date_var}'
) a 
left join dim.dim_short_play_info_view  b on a.short_play_code = b.short_play_code
where b.short_play_code is null
group by 1,2