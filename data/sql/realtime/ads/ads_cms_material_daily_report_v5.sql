insert overwrite ads.ads_cms_material_daily_report_v5 partition (dt='${date_var}')
with match_pay as (
    select adm.dt,adm.ad_id,count(distinct adm.user_id) as pay_unt,count(1) as pay_cnt
    from(-- 具体匹配
        select dt,id, user_id,ad_id, create_time, create_time2
        from(
            select dt,id, user_id,ad_id, create_time,lead(create_time,1,'9999-12-31 23:59:59') over(partition by user_id order by create_time)  create_time2
            from dwd.dwd_ad_bs_ad_match_view
            where dt='${date_var}' and is_valid_report_v5 = 1 and trim(campaign_id) <>  ''
        ) t
    ) adm
    join (
        select dt,1 as type,user_id,dollar as pay_amt,pay_time
        from dwd.dwd_trade_bs_order_view
        where dt='${date_var}' and order_status in(2,5)
        union all
        select dt,2 as type,user_id,real_dollar as pay_amt,create_time
        from dwd.dwd_trade_subscription_user_view
        where dt='${date_var}' and status in(1,2,5) and first_subscription=1
    ) pay on adm.dt=pay.dt and adm.user_id = pay.user_id and adm.create_time<=pay.pay_time and adm.create_time2>pay.pay_time
    group by 1,2
)
select a.start_time_day as dt,
       a.id,
       a.ad_channel,
       a.material_id,
       a.optimizer,
       a.spend,
       a.cpc,
       a.cpm,
       a.impressions,
       a.clicks,
       a.ctr,
       a.ads_num,
       a.registration,
       a.app_install,
       a.real_time_app_install,
       a.conversion,
       match_pay.pay_unt as pay_unt,
       -- dim_hi_video_ad_view
       b.media_material_id,
       b.video_create_time,
       b.campaign_id,
       b.campaign_name,
       b.ad_group_id,
       b.ad_group_name,
       b.ad_id,
       b.ad_name,
       -- dim_hi_material_view
       c.title,
       c.cover_id,
       c.frame_extraction_cover,
       c.video_url,
       c.producer,
       c.short_play_id,
       c.duration,
       now() as etl_tm
from dwd.dwd_ad_mg_material_daily_report_view a
left join dim.dim_mg_video_ad_view b on a.ad_id=b.ad_id
left join dim.dim_mg_material_view c on a.material_id=c.id
left join match_pay on a.start_time_day=match_pay.dt and a.ad_id=match_pay.ad_id
where start_time_day='${date_var}';