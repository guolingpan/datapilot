insert overwrite ads.ads_bi_campaign_pay_report_1d partition(dt = '${date_var}')


with campaign_match as (
    select * 
    from (
        select 
        a.dt
        ,a.id
        ,a.user_id
        ,a.utm_source
        ,a.create_time
        ,a.campaign_id
        ,c.id          team_id
        ,lead(a.create_time,1,'9999-12-31 23:59:59') over(partition by a.user_id order by a.create_time)  create_time2
        ,row_number()                              over(partition by a.user_id order by a.create_time)  campaign_rnk
        ,c.return_cycle
        from  dwd.dwd_ad_bs_ad_match_view              a
        left join  dim.dim_bs_promotion_view           b       on a.campaign_id = b.campaign_id
        left join  dim.dim_mg_distribution_team_view   c       on b.team_id     = c.team_id         
        where dt<= '${date_var}'
    ) t 
    where campaign_rnk = 1 and lower(utm_source) = 'cps'
)

, order_tb as (
    select
        a.dt
        ,ifnull(a.country_code,'')                     country_code
        ,ifnull(a.campaign_id,'')                      campaign_id
        ,ifnull(a.platform,0)                          platform
        ,b.team_id
        ,sum(a.dollar)                                 campaign_order
        ,sum(a.real_dollar_net)                        campaign_order_net
        ,sum(if(a.dt = b.dt ,a.dollar,0))              new_user_order
        ,bitmap_agg(if(a.dt = b.dt ,a.user_id,0))      new_order_unt
    from (
        select  dt,user_id,dollar,real_dollar_net,country_code,campaign_id,platform,ad_match_id,pay_time
        from dwd.dwd_trade_bs_order_view 
        where dt = '${date_var}'and  order_status  = 2

        union all 

        select 
            w1.dt,null user_id,w1.dollar,w1.real_dollar_net,w2.country_code,w2.campaign_id,w2.platform,w2.ad_match_id,w2.pay_time
        from  dwd.dwd_trade_bs_order_view w1 
        left join  (
            select *  from  dwd.dwd_trade_bs_order_view  where order_status = 2
        ) w2  on replace(w1.order_no,'-refund','') = w2.order_no
        where w1.dt = '${date_var}'and w1.order_status in (4,5)
    )       a 
    join campaign_match                    b on a.ad_match_id = b.id and b.create_time2 > a.pay_time
    where a.dt = '${date_var}'and  TIMESTAMPDIFF(SECOND, b.create_time, a.pay_time) between 0 and 3600 * 24 * b.return_cycle
    group by 1,2,3,4,5
)
,subscription as (
    select
        a.dt
        ,ifnull(a.country_code,'')                     country_code
        ,ifnull(a.campaign_id,'')                      campaign_id
        ,ifnull(a.platform,0)                          platform
        ,b.team_id
        ,sum(a.real_dollar)                            campaign_subscription
        ,sum(a.real_dollar_net)                        campaign_subscription_net
        ,sum(if(a.dt = b.dt ,a.real_dollar,0))         new_user_subscription
        ,bitmap_agg(if(a.dt = b.dt ,a.user_id,0))      new_subscription_unt
    from (
        select  dt,user_id,real_dollar,real_dollar_net,country_code,campaign_id,platform,ad_match_id,pay_time
        from dwd.dwd_trade_subscription_user_view 
        where dt = '${date_var}'and  status  in (1,2)

        union all 

        select 
            w1.dt,null user_id,w1.real_dollar,w1.real_dollar_net,w2.country_code,w2.campaign_id,w2.platform,w2.ad_match_id,w2.pay_time
        from  dwd.dwd_trade_subscription_user_view w1 
        left join  (
            select *  from  dwd.dwd_trade_subscription_user_view  where status in (1, 2)
        ) w2  on replace(w1.order_no,'-refund','') = w2.order_no
        where w1.dt = '${date_var}'and w1.status in (4,5)
    )       a 
    join campaign_match                    b on a.ad_match_id = b.id and b.create_time2 > a.pay_time
    where a.dt = '${date_var}'and  TIMESTAMPDIFF(SECOND, b.create_time, a.pay_time) between 0 and 3600 * 24 * b.return_cycle
    group by 1,2,3,4,5
)
,ad as (
    select
     a.dt
     ,ifnull(a.country_code,'')                                        country_code
     ,ifnull(b.campaign_id,'')                                         campaign_id
     ,ifnull(a.platform,0)                                             platform
     ,b.team_id
     ,sum(ifnull(dollar_fix * air.rate,dollar_fix) )                   campaign_ad_amt_fix
     ,sum(if(a.dt = b.dt,ifnull(dollar_fix * air.rate,dollar_fix),0))  new_ad_income_fix
    from (
       select * , if(app_version in ('1.0.9','1.1.0') ,ecpm/1000000,ecpm)  dollar_fix
       from  (
                select  *
                    ,get_json_object(event_extra,'$.ecpm')       ecpm
                    ,get_json_object(event_extra,'$.ad_unit_id') ad_unit_id
                    ,row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) rnk
                from dwd.dwd_flow_app_event_all_view  a
                where a.dt = '${date_var}'  and a.event_name =  'ad_revenue'
        )  t
        where rnk = 1
    ) a  
    join campaign_match  b                            on  a.user_id = b.user_id and a.server_time between b.create_time and b.create_time2
    left join dim.dim_admob_amt_fix_rate_info   air   on  a.dt = air.dt and  ifnull(a.country_code,'') = ifnull(air.country_code,'') and a.ad_unit_id = air.ad_unit
    where   TIMESTAMPDIFF(SECOND, b.create_time, a.server_time) between 0 and 3600 * 24 * b.return_cycle
    group by 1,2,3,4,5
)
,pay as (
    select
    dt
    ,ifnull(a.country_code,'')    country_code
    ,ifnull(a.campaign_id,'')     campaign_id
    ,ifnull(a.platform,0)         platform
    ,d.id                                      team_id
    ,sum(all_income_fix_amt)                                                                          all_income_fix
    ,sum(order_amt)                                                                                   all_order
    ,sum(subscription_amt)                                                                            all_subscription
    ,sum(ad_amt_fix)                                                                                  all_ad_income_fix
    
    from ads.ads_wide_user_order_subscrible_ad_1d  a
    left join dim.dim_mg_campaign_info_view        b  on a.campaign_id = b.campaign_id
    left join dim.dim_bs_promotion_view            c  on a.campaign_id = c.campaign_id
    left join dim.dim_mg_distribution_team_view    d  on c.team_id = d.team_id
    where dt = '${date_var}' and lower(b.channel) = 'cps'
    group by  1,2,3,4,5
)


,user as (
    select
    a.dt
    ,ifnull(upper(b.country_code),'')    country_code
    ,ifnull(a.campaign_id,'')     campaign_id
    ,ifnull(b.platform,0)         platform
    ,a.team_id
    ,count(distinct a.user_id)   new_user_count
    from campaign_match  a
    left join dim.dim_user_account_view        b  on a.user_id = b.user_id
    where a.dt = '${date_var}'
    group by  1,2,3,4,5
)


,url_click as (
    select 
        a.dt
        ,'' country_code
        ,b.campaign_id
        ,a.platform
        ,d.id    team_id
        ,count(*)  clicks
    from dwd.dwd_flow_short_link_url_click_view  a
    left join dim.dim_mg_short_link_url_view     b  on a.short_link_url = b.short_link_url
    left join dim.dim_bs_promotion_view          c  on b.campaign_id    = c.campaign_id
    left join dim.dim_mg_distribution_team_view  d  on c.team_id        = d.team_id
    left join dim.dim_mg_campaign_info_view      e  on b.campaign_id    = e.campaign_id
    where a.dt = '${date_var}' and lower(e.channel) = 'cps'
    group by 1,2,3,4,5

)


,refund as (

    select 
        dt
        ,country_code
        ,campaign_id
        ,platform
        ,team_id
        ,abs(sum(pay_net_amt))   all_refund_amt
    from  (
        select 
            dt
            ,ifnull(a.country_code,'')    country_code
            ,ifnull(a.campaign_id,'')     campaign_id
            ,ifnull(a.platform,0)         platform
            ,d.id                         team_id
            ,sum(a.pay_net_amt)           pay_net_amt
        from  dwm.dwm_trade_user_order_1d              a
        left join dim.dim_mg_campaign_info_view        b  on a.campaign_id = b.campaign_id
        left join dim.dim_bs_promotion_view            c  on a.campaign_id = c.campaign_id
        left join dim.dim_mg_distribution_team_view    d  on c.team_id = d.team_id
        where dt = '${date_var}' and lower(b.channel) = 'cps' and order_status in (4,5)
        group by 1,2,3,4,5

        union all 

        select 
            dt
            ,ifnull(a.country_code,'')    country_code
            ,ifnull(a.campaign_id,'')     campaign_id
            ,ifnull(a.platform,0)         platform
            ,c.id                         team_id
            ,sum(a.pay_net_amt)           pay_net_amt
        from  dwm.dwm_trade_user_subscribe_1d          a
        left join dim.dim_mg_campaign_info_view        b  on a.campaign_id = b.campaign_id
        left join dim.dim_bs_promotion_view            c  on a.campaign_id = c.campaign_id
        left join dim.dim_mg_distribution_team_view    d  on c.team_id = d.team_id
        where dt = '${date_var}' and lower(b.channel) = 'cps' and  status in (4,5)
        group by 1,2,3,4,5
    ) t group by  1,2,3,4,5
)


, campaign_pay as  (
    select
         COALESCE(t1.country_code,t2.country_code,t3.country_code,t4.country_code,t5.country_code,t6.country_code,t7.country_code,'')        country_code
        ,COALESCE(t1.campaign_id ,t2.campaign_id ,t3.campaign_id ,t4.campaign_id ,t5.campaign_id ,t6.campaign_id ,t7.campaign_id ,0)        campaign_id
        ,COALESCE(t1.platform    ,t2.platform    ,t3.platform    ,t4.platform    ,t5.platform    ,t6.platform    ,t7.platform,0)             platform
        ,COALESCE(t1.team_id     ,t2.team_id     ,t3.team_id     ,t4.team_id     ,t5.team_id     ,t6.team_id     ,t7.team_id,0)              team_id
        ,max(t5.new_user_count)                                                                                                              new_user_count
        ,bitmap_union_count(bitmap_or(ifnull(t1.new_order_unt,bitmap_empty()),ifnull(t2.new_subscription_unt,bitmap_empty())))               new_user_pay_count
        ,ifnull(max(t1.new_user_order),0) + ifnull(max(t2.new_user_subscription),0)                                                          new_user_income_fix
        ,max(t1.new_user_order)                                                                                                              new_user_order
        ,max(t2.new_user_subscription)                                                                                                       new_user_subscription
        ,max(t3.new_ad_income_fix)                                                                                                           new_ad_income_fix
        ,max(t7.all_refund_amt)                                                                                                              all_refund_amt
        ,max(t4.all_income_fix)                                                                                                              all_income_fix
        ,max(t4.all_order)                                                                                                                   all_order
        ,max(t4.all_subscription)                                                                                                            all_subscription
        ,max(t4.all_ad_income_fix)                                                                                                           all_ad_income_fix
        ,ifnull(max(t1.campaign_order),0) + ifnull(max(t2.campaign_subscription),0)                                                          campaign_all_income_fix
        ,max(t1.campaign_order)                                                                                                              campaign_order
        ,max(t2.campaign_subscription)                                                                                                       campaign_subscription
        ,max(t3.campaign_ad_amt_fix)                                                                                                         campaign_ad_amt_fix
        ,ifnull(max(t1.campaign_order_net),0) + ifnull(max(t2.campaign_subscription_net),0)                                                  campaign_all_income_net
        ,max(t6.clicks)                                                                                                                      clicks
    from       order_tb      t1
    full join  subscription  t2  on   t1.dt = t2.dt  and   t1.country_code = t2.country_code   and t1.campaign_id = t2.campaign_id and t1.platform = t2.platform
    full join  ad            t3  on   t1.dt = t3.dt  and   t1.country_code = t3.country_code   and t1.campaign_id = t3.campaign_id and t1.platform = t3.platform
    full join  pay           t4  on   t1.dt = t4.dt  and   t1.country_code = t4.country_code   and t1.campaign_id = t4.campaign_id and t1.platform = t4.platform
    full join  user          t5  on   t1.dt = t5.dt  and   t1.country_code = t5.country_code   and t1.campaign_id = t5.campaign_id and t1.platform = t5.platform
    full join  url_click     t6  on   t1.dt = t6.dt  and   t1.country_code = t6.country_code   and t1.campaign_id = t6.campaign_id and t1.platform = t6.platform
    full join  refund        t7  on   t1.dt = t7.dt  and   t1.country_code = t7.country_code   and t1.campaign_id = t7.campaign_id and t1.platform = t7.platform
    group by 1,2,3,4
)


, campaign_pay2 as  (
        select 
        '${date_var}'  dt
        ,a.*
        ,case mode when 1 then  
                                case rebate_type when  1 then    
                                                        case platform when 1 then campaign_all_income_fix * (1 - b.android_channel_fee/100)  * rebate_value/100
                                                                    when 2 then campaign_all_income_fix * (1 - b.ios_channel_fee/100) * rebate_value/100
                                                            else 0 end 
                                                when 2 then campaign_all_income_net * rebate_value/100
                                                when 3 then campaign_all_income_fix * rebate_value/100
                                    else 0 end      
                --   when 2 then  rebate_value
                  when 3 then  new_user_count * rebate_value
                  when 4 then  clicks * rebate_value
                  when 5 then  0
                         else  0  end  spend  

      ,case mode when 1 then  
                                case when platform = 1 then campaign_all_income_fix * b.android_channel_fee/100  
                                    when platform = 2 then campaign_all_income_fix * b.ios_channel_fee/100
                                    else 0 end 
                        else 0   end  channel_amt  
        ,b.mode           --关联得到
        ,b.create_by          --关联得到
        from campaign_pay   a 
        left join dim.dim_mg_team_contract_view   b on a.team_id = b.team_id and  '${date_var}' >=  b.start_time  and '${date_var}' <= b.end_time 

        union all 

        select 
        '${date_var}'  dt
        ,'' country_code
        ,0 campaign_id
        ,0 platform
        ,0 team_id
        ,null new_user_count
        ,null new_user_pay_count
        ,null new_user_income_fix
        ,null new_user_order
        ,null new_user_subscription
        ,null new_ad_income_fix
        ,null all_refund_amt
        ,null all_income_fix
        ,null all_order
        ,null all_subscription
        ,null all_ad_income_fix
        ,null campaign_all_income_fix
        ,null campaign_order
        ,null campaign_subscription
        ,null campaign_ad_amt_fix
        ,null campaign_all_income_net
        ,null clicks
        ,rebate_value   spend
        ,0              channel_amt
        ,mode
        ,create_by

        from dim.dim_mg_team_contract_view
        where  '${date_var}' >=  start_time  and '${date_var}' <= end_time 
        and mode = 2

)

select 
*
,spend/clicks   cpc
,spend/new_user_count    cpi
,now() update_time
from  campaign_pay2


