insert overwrite ads.ads_core_day_metrics_monitoring_1d_mid partition(dt = '${date_var}')

select 
 '${date_var}'  dt
,coalesce(a.platform    ,b.platform    ,c.platform    ,d.platform    ,'other')      platform
,coalesce(a.country_code,b.country_code,c.country_code,d.country_code,'other')      country_code
,coalesce(a.app_version ,b.app_version ,c.app_version ,d.app_version ,'other')      app_version
,ifnull(max(a.all_income),0)                                                        all_income
,ifnull(max(a.new_all_income),0)                                                    new_all_income
,bitmap_union(a.new_pay_unt)                                                        new_pay_unt
,bitmap_union(b.dau)                                                                dau
,bitmap_union(c.new_unt)                                                            new_unt
,ifnull(max(d.recharge_show_cnt),0)                                                 recharge_show_cnt
,ifnull(max(d.order_create_cnt),0)                                                  order_create_cnt
from  (
    select 
    platform
        ,country_code
        ,app_version
        ,ifnull(sum(all_income_fix_amt),0)  all_income 
        ,ifnull(sum(new_user_all_income_fix),0) new_all_income
        ,bitmap_agg(if(new_user_order_cnt > 0 or new_user_subscription_cnt > 0,user_id,null)) new_pay_unt
    from  ads.`ads_wide_user_order_subscrible_ad_1d`
    where dt =  '${date_var}'
    group by 1,2,3
)  a
full join  (
    select
        platform
        ,country_code
        ,app_version
        ,bitmap_agg(user_id) dau
    from dwm.dwm_user_wide_active_1d  
    where dt = '${date_var}' and event_name in  ('interactive','app_start','app_launch')
    group by 1,2,3
)  b  on a.platform = b.platform and a.country_code = b.country_code and a.app_version = b.app_version
full join  (
    select
        a.platform
        ,upper(a.country_code)  country_code
        ,a.app_version
        ,bitmap_agg(a.user_id) new_unt
    from dwm.dwm_user_wide_active_1d      a
    join (
	    select 
	       distinct ifnull(user_id,match_id) user_id
	    from  ads.ads_wide_user_create_v3_1d
	    where dt = '${date_var}' 
    )   b  on a.user_id = b.user_id
    where a.dt = '${date_var}'
    group by 1,2,3
    
) c    on a.platform = c.platform and a.country_code = c.country_code and a.app_version = c.app_version

full join (

    select 
         t1.platform
        ,t1.country_code
        ,t1.app_version
        ,sum(t1.recharge_show_cnt)  recharge_show_cnt
        ,sum(t2.order_create_cnt)   order_create_cnt
    from  (
        select platform,upper(country_code)  country_code,app_version,user_id,sum(1) recharge_show_cnt
        from  dwm.`dwm_trade_user_recharge_show_1d`
        where dt = '${date_var}' and event_name = 'recharge_show'
        group by 1,2,3,4
    ) t1 
    left join (
        select platform,user_id,sum(order_create_cnt) order_create_cnt
        from dwm.dwm_trade_wide_order_create_info_1d
        where  dt =  '${date_var}'
        group by 1,2
    ) t2 on t1.platform = t2.platform and t1.user_id = t2.user_id
    group by 1,2,3
)  d   on a.platform = d.platform and a.country_code = d.country_code and a.app_version = d.app_version
where coalesce(a.platform    ,b.platform    ,c.platform    ,d.platform)  in (1,2)
group by 1,2,3,4
