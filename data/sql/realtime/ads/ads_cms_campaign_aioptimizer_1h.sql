insert overwrite ads.`ads_cms_campaign_aioptimizer_1h`  partition(dt='2026-03-19')

with cost as (
    select
         hour(create_time)                                    `hour`
        ,ifnull(campaign_id,'')                               campaign_id
        ,ifnull(ad_id,'')                                     ad_id
        ,sum(spend)                                           spend
        ,sum(clicks)                                          clicks
        ,sum(impressions)                                     impressions
    from dwd.dwd_ad_mg_material_daily_report_view w1
    where start_time_day = '2026-03-19'
    group by 1,2,3
)
,user_info1  as (
    select
        `hour`
        ,user_id
        ,max(campaign_id)   campaign_id
        ,max(ad_id)         ad_id
    from  (
        select hour(create_time) `hour`, user_id, campaign_id, ad_id from dwd.dwd_ad_bs_ad_match_view where dt = '2026-03-19' and  is_valid_report_v3 = 1
        union all
        select hour(create_time) `hour`, user_id, null,         null from dim.dim_user_account_view   where dt = '2026-03-19'
    ) t
    group by 1,2
)
,user_info2 as (
    select
     `hour`
     ,ifnull(campaign_id,'') campaign_id
     ,ifnull(ad_id,'')      ad_id
     ,count(distinct user_id) new_user_count
    from  user_info1
    group by 1,2,3
)

,all_income1 as (


    select 
     hour(a.create_time)          `hour`
     ,ifnull(a.campaign_id,'')    campaign_id
     ,ifnull(b.ad_id,'')          ad_id     
     ,a.user_id
     ,sum(a.dollar)               pay_amt
    from dwd.dwd_trade_bs_order_view                  a 
    left join dwd.dwd_ad_bs_ad_match_view             b on a.ad_match_id= b.id
    where a.dt = '2026-03-19' and order_status in (2 ,5)
    group by 1,2,3,4

    union all 

    select 
     hour(a.create_time)          `hour`
     ,ifnull(a.campaign_id,'')    campaign_id
     ,ifnull(b.ad_id,'')          ad_id     
     ,a.user_id
     ,sum(a.real_dollar)               pay_amt
    from dwd.dwd_trade_subscription_user_view              a 
    left join dwd.dwd_ad_bs_ad_match_view             b on a.ad_match_id= b.id
    where a.dt = '2026-03-19' and     status in (1, 2 ,5)   
    group by 1,2,3,4   
)

, all_income2 as (
   select 
    a.`hour`
    ,a.campaign_id
    ,a.ad_id
    ,sum(a.pay_amt)   pay_amt
   from all_income1 a 
   join (
     select distinct `hour` , user_id
     from user_info1
   )  b   on a.hour = b.hour and  a.user_id = b.user_id
   group by 1,2,3
)


select 
'2026-03-19'                                            dt
,md5(concat_ws('-',a.hour,a.campaign_id,a.ad_id))              md5_key
,a.*
,ad.ad_group_id
,ad.ad_group_name
,ad.ad_name
,ad.media_type  utm_source
,now() etl_time
from  (
    select 
        
         coalesce(a.`hour`,b.`hour`,c.`hour`)                   `hour`
        ,coalesce(a.campaign_id,b.campaign_id,b.campaign_id)    campaign_id
        ,coalesce(a.ad_id,b.ad_id)                              ad_id
        ,max(a.spend)                                           spend
        ,max(a.clicks)                                          clicks
        ,max(a.impressions)                                     impressions

        ,max(b.new_user_count)                                  new_user_count
        ,max(c.pay_amt)                                         pay_amt                     

    from       cost        a  
    full join  user_info2  b   on a.hour = b.hour and a.campaign_id = b.campaign_id and a.ad_id = b.ad_id
    full join  all_income2 c   on b.hour = c.hour and b.campaign_id = c.campaign_id and b.ad_id = c.ad_id
    group by 1,2,3
)  a 
left join dim.dim_mg_video_ad_view ad  on a.campaign_id = ad.campaign_id and  a.ad_id = ad.ad_id

