
insert overwrite ads.ads_bs_natural_user_short_play_stats_v2_bak PARTITION(dt='${date_var}')

with   tmp_natrual_user_short_play_v2  as
(
        select
        ifnull(b.country_code,'')  country_code
        ,ifnull(b.short_play_id,0)  short_play_id
        ,sum(if(a.flag = 'order'        , a.real_dollar, 0 )) all_order
        ,sum(if(a.flag = 'subscription' , a.real_dollar, 0 )) all_subscription
        ,sum(if(a.flag = 'ad'           , a.real_dollar, 0 )) all_ad_income
        ,sum(if(a.flag = 'ad'           , a.fix_dollar, 0 ))  all_ad_income_fix

        ,sum(if(a.flag = 'order'        and b.is_new_user = 'Y'  , a.real_dollar, 0 )) new_user_order
        ,sum(if(a.flag = 'subscription' and b.is_new_user = 'Y'  , a.real_dollar, 0 )) new_user_subscription
        ,sum(if(a.flag = 'ad'           and b.is_new_user = 'Y'  , a.real_dollar, 0 )) new_ad_income
        ,sum(if(a.flag = 'ad'           and b.is_new_user = 'Y'  , a.fix_dollar, 0 ))  new_ad_income_fix

        ,count(distinct if( a.flag <> 'refund', a.user_id,null))               pay_user_count

        ,count(distinct if( a.flag = 'order'        ,  a.user_id , null ))    order_user_count
        ,count(distinct if( a.flag = 'subscription' ,  a.user_id , null ))    subscription_user_count
        ,count(distinct if( a.flag = 'refund'       ,  a.user_id , null ))    refund_user_count
        ,count(distinct if( a.flag = 'ad'           ,  a.user_id , null ))    ad_income_user_count

        ,count(distinct if(a.flag <> 'refund'       and b.is_new_user = 'Y'  ,  a.user_id  , null) )    new_user_pay_count
        ,count(distinct if(a.flag = 'order'         and b.is_new_user = 'Y'  ,  a.user_id  , null ))    new_user_order_count
        ,count(distinct if(a.flag = 'subscription'  and b.is_new_user = 'Y'  ,  a.user_id  , null ))    new_user_subscription_count
        ,count(distinct if(a.flag = 'refund'        and b.is_new_user = 'Y'  ,  a.user_id  , null ))    new_user_refund_count
        ,count(distinct if(a.flag = 'ad'            and b.is_new_user = 'Y'  ,  a.user_id  , null ))    new_user_ad_income_count

        from( select user_id, dollar  real_dollar, null    fix_dollar, 'order'  flag
        from ods.ods_bs_order
        where to_date(CONVERT_TZ(pay_time, '+00:00',  '+08:00')) = to_date('${date_var}')     and   order_status in (2,5)   and is_test = 2
        union all
        select user_id, real_dollar real_dollar, null    fix_dollar, 'subscription'  flag
        from ods.ods_bs_subscription_user
        where to_date(CONVERT_TZ(create_time,  '+00:00', '+08:00')) = to_date('${date_var}')  and   status in (1,2,5)   and is_test = 2
        union all
        select user_id,real_dollar real_dollar,null    fix_dollar,'refund'  flag
        from ods.ods_bs_subscription_user
        where to_date(CONVERT_TZ(create_time,  '+00:00', '+08:00')) = to_date('${date_var}')  and   status in (4,5)   and is_test = 2
        union all
        select
            a.user_id,
            get_json_object(a.event_extra,"$.ecpm")  real_dollar,
            get_json_object(a.event_extra,"$.ecpm") * ifnull(b.rate,1)  fix_dollar,
            'ad'  flag
        from
            dwd.dwd_app_event_all_ad_impressions_1d a
            left join dwd.dwd_ad_income_rate_1d  b
            on  a.dt = b.dt  and ifnull(a.country_code,'') = ifnull(b.country_code,'')  and get_json_object(event_extra,"$.ad_unit_id") = b.ad_unit
        where a.dt =  to_date('${date_var}')


        ) a
        left join(
        select * ,if(to_date(CONVERT_TZ(create_time,'+00:00','+08:00')) = to_date('${date_var}'),'Y',null) is_new_user
        from  ods.ods_bs_user
        ) b on a.user_id = b.user_id
        left join ods.ods_bs_ad_match c on a.user_id = c.user_id and c.is_stat_report = 1
        left join ods.ods_bs_white_device d on   b.device_code = d.device_code or b.user_id = d.user_id
        where c.campaign_id is null and (d.device_code is null or d.user_id is null)
        group by ifnull(b.country_code,''),b.short_play_id

)


select
    '${date_var}'
    ,ifnull(a.country_code,'')
    ,ifnull(a.short_play_id,0)
    ,b.all_order + b.all_subscription + b.all_ad_income                              all_income
    ,b.all_order + b.all_subscription                                                all_pay
    ,b.all_ad_income
    ,b.new_user_order + b.new_user_subscription + b.new_ad_income                    new_user_income
    ,b.new_user_order + b.new_user_subscription                                      new_user_pay
    ,b.new_ad_income
    ,a.new_user_count
    ,b.new_user_pay_count
    ,b.pay_user_count
    ,b.all_order
    ,b.all_subscription
    ,b.new_user_order
    ,b.new_user_subscription
    ,b.order_user_count
    ,b.subscription_user_count
    ,b.new_user_order_count
    ,b.new_user_subscription_count
    ,'2024-09-05 12:00:00' create_time
    ,now() update_time
    ,b.all_order + b.all_subscription + b.all_ad_income_fix                              all_income_fix
    ,b.all_ad_income_fix
    ,b.new_user_order + b.new_user_subscription + b.new_ad_income_fix                    new_user_income_fix
    ,b.new_ad_income_fix
    ,b.refund_user_count
    ,b.new_user_refund_count

from
(
    select
    ifnull(country_code,'') country_code,
    ifnull(short_play_id,0) short_play_id,
    count(distinct if(is_new_user = 'Y' and is_ad_match_user  <> 'Y' ,id,null))  new_user_count
    from  dws.dws_user_behavior_1d where dt = '${date_var}'
    group by ifnull(country_code,''),ifnull(short_play_id,0)
)  a
join   tmp_natrual_user_short_play_v2 b on a.country_code = b.country_code and a.short_play_id  = b.short_play_id
;