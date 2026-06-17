insert overwrite dwm.dwm_trade_user_online_subscribe_1d
with se as(
    select date(min(start_time)) as start_dt,date(max(end_time)) as end_dt
    from dwd.dwd_trade_subscription_user_view
    where status=1
), dt_range as(
    select dt
    from(
        select date(date_add(start_dt,rn-1)) as dt
        from(
        select start_dt,row_number() over(partition by start_dt order by start_dt) as rn
        from(
            select start_dt,split(repeat(',',datediff(end_dt,start_dt)),',') as arr from se a
            )t1 lateral view explode(arr) t
        )t2
    )t3
    where dt>='2025-04-19' and dt<'2028-01-01' --分批
)
select a.user_id,a.product_id,a.platform,a.country_code,a.source,a.app_version,a.campaign_id,a.ad_match_id,a.short_play_id,
       cast(a.short_play_code as bigint),a.episode,
       b.create_time as reg_tm,datediff(c.dt,b.create_time) as reg_days,b.device_id as reg_device_id,b.country_code as reg_country_code,
       b.platform as reg_platform,b.short_play_id as fst_unlock_sp_id,
       min(a.create_time) as fst_tm,
       max(a.create_time) as lst_tm,
       current_timestamp() as etl_tm,
       c.dt
from dt_range c
left join dwd.dwd_trade_subscription_user_view a on a.status=1 and date(a.start_time)<=c.dt and date(a.end_time)>=c.dt
left join dim.dim_user_account_view b on a.user_id=b.user_id
group by c.dt,a.user_id,a.product_id,a.platform,a.country_code,a.source,a.app_version,a.campaign_id,a.ad_match_id,a.short_play_id,
a.short_play_code,a.episode,b.create_time ,datediff(c.dt,b.create_time),b.device_id ,b.country_code,b.platform,b.short_play_id;