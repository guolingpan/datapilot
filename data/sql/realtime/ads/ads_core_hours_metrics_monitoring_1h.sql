    
    
--短剧播放率

insert overwrite  ads.ads_core_hours_metrics_monitoring_1h partition(dt='${date_var}')
select 
    a.dt
    ,a.hours 
    ,null platform
    ,null app_version
    ,ifnull(b.immersion_unt,0)              immersion_unt
    ,ifnull(a.login_unt,0)                  login_unt
    ,ifnull(b.immersion_unt/a.login_unt,0)  play_rate         

    ,null order_create_cnt     
    ,null recharge_show_cnt            
    ,null pay_conversion_rate      

    ,null hours_income                              
    ,null hours_active_user_count                    
    ,null hours_arpu                              
    ,now() 
from  (
    select
        dt
        ,hour(server_time) hours
        ,count(distinct user_id) login_unt
    from  dwd.dwd_flow_app_event_all_view
    where  dt =  '${date_var}' and event_name in ('interactive','app_start','app_launch')
    group by 1,2
)  a
left join (
    select
        dt
        ,hour(server_time) hours
        ,count(distinct if(get_json_object(event_extra,'$.scene') = 'immersion',user_id,null)) immersion_unt
    from  dwd.dwd_flow_app_event_all_view
    where  dt =  '${date_var}' and event_name = 'reel_play'
    group by 1,2
)  b  on a.dt = b.dt and a.hours = b.hours


union all 

--付费面板转化率
select 
    a.dt
    ,a.hours 
    ,a.platform
    ,null app_version
    
    ,null 
    ,null 
    ,null 

    ,ifnull(b.order_create_cnt,0)                       order_create_cnt
    ,ifnull(a.recharge_show_cnt,0)                      recharge_show_cnt
    ,ifnull(b.order_create_cnt/a.recharge_show_cnt,0)   pay_conversion_rate

    ,null 
    ,null 
    ,null
    ,now() 
from  (
        select
        dt
        ,hour(server_time) hours
        ,platform
        ,sum(1) recharge_show_cnt
    from  dwd.dwd_flow_app_event_all_view
    where  dt =  '${date_var}' and event_name = 'recharge_show' and platform in (1,2)
    group by 1,2,3
)  a
left join (
    select
        dt
        ,hour(server_time) hours
        ,platform
        ,sum(case when platform = 2 and  version_compare(app_version,'1.6.5') <  0   and event_name  = 'order_create' then 1 
                  when platform = 2 and  version_compare(app_version,'1.6.5') >= 0   and event_name  = 'order_show'   then 1 
                  when platform = 1 and  event_name = 'order_show' then  1
                  else 0 end)                order_create_cnt
    from  dwd.dwd_flow_app_event_all_view
    where  dt =  '${date_var}' and event_name in ('order_show','order_create')
    group by 1,2,3
)  b  on a.dt = b.dt and a.hours = b.hours and a.platform = b.platform


union all 


  --ARPU小时

select 
    dt
    ,hours
    ,platform
    ,app_version

    ,null
    ,null
    ,null

    ,null
    ,null
    ,null 
    
    ,ifnull(sum(amount),0)            hours_income 
    ,ifnull(sum(dau),0)               hours_active_user_count 
    ,ifnull(sum(amount)/sum(dau),0)   hours_arpu 
    ,now()
from  (
    

    select 
        dt
        ,hours
        ,platform
        ,app_version
        ,sum(amount)  amount
        ,null dau
    from  (
        select
            dt
            ,hour(create_time)  hours
            ,platform
            ,app_version
            ,sum(dollar)  amount
        from dwd.dwd_trade_bs_order_view
        where dt =  '${date_var}' and order_status in (2,5)
        group by 1,2,3,4

        union all 

        select
            dt
            ,hour(create_time)  hours
            ,platform
            ,app_version
            ,sum(real_dollar)  amount
        from dwd.dwd_trade_subscription_user_view
        where dt =  '${date_var}' and status in (1,2,5)
        group by 1,2,3,4
    )  t
    group by 1,2,3,4



    union all 
    select
            a.dt
            ,a.hours
            ,a.platform
            ,a.app_version
            ,sum(ifnull(c.rate,1) * ecpm)  as ad_amt
            ,null dau
    from (
       select 
        dt
        ,hour(server_time) hours
        ,platform
        ,app_version
        ,country_code
        ,get_json_object(event_extra,'$.ad_unit_id')  ad_unit_id
        ,get_json_object(event_extra,'$.ecpm')       ecpm
        ,row_number()over(partition by dt,event_id,event_name order by server_time desc )  rnk
       from  dwd.dwd_flow_app_event_all_view 
       where dt = '${date_var}' and event_name = 'ad_revenue' 
    )    a
    left join dim.dim_admob_amt_fix_rate_info  c on a.dt = c.dt and ifnull(a.country_code,'') = ifnull(c.country_code,'') and a.ad_unit_id = c.ad_unit
    where rnk = 1
    group by  1,2,3,4
    union all 
    select  
        dt
        ,hour(server_time) hours
        ,platform
        ,app_version
        ,null amount
        ,count(distinct user_id)  dau
from  dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name in  ('interactive','app_start','app_launch')
group by 1,2,3,4
) t 
group by 1,2,3,4

