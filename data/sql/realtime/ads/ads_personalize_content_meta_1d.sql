insert overwrite  ads.ads_personalize_content_meta_1d partition(dt='${date_var}')

select 
    a.dt
    ,a.user_id
    ,c.sex
    ,c.language_code
    ,c.country_code
    ,c.platform
    ,c.create_time
    ,c.device_model
    ,greatest(ifnull(a.is_pay_user,0),ifnull(b.is_pay_user,0))  is_pay_user
    ,a.subscrible_type
    ,a.subscribe_end_tm
    ,a.is_online
    ,concat_ws(',',a.campaign_short_play_code,b.campaign_short_play_code)  campaign_short_play_code
    ,concat_ws(',',a.doudi_short_play_code   ,b.doudi_short_play_code)     doudi_short_play_code
    ,ifnull(a.pay_total_cnt,0) + ifnull(b.pay_total_cnt,0)                 pay_total_cnt
    ,ifnull(a.pay_total_amt,0) + ifnull(b.pay_total_amt,0)                 pay_total_amt
    ,greatest(ifnull(a.max_pay_amt,0),ifnull(b.max_pay_amt,0))                                 max_pay_amt
    ,ifnull(a.login_total_cnt,0) + ifnull(b.login_total_cnt,0)             login_total_cnt
    ,ifnull(a.active_day_total_cnt,0) + ifnull(b.active_day_total_cnt,0)   active_day_total_cnt

    ,LEAST(ifnull(a.fst_pay_amt,0),ifnull(b.fst_pay_amt,0))                fst_pay_amt
    ,greatest(ifnull(a.lst_pay_amt,0),ifnull(b.lst_pay_amt,0))             lst_pay_amt
    ,short_play_code
    ,now()                                                                 etl_tm
from  ( 
    select 
        '${date_var}' dt
        ,a.user_id
        ,if(b.user_id is not null,1,0) is_pay_user
        ,c.subscrible_type
        ,c.end_time_real                subscribe_end_tm
        ,if(c.user_id is not null,1,0)  is_online 
        ,d.campaign_short_play_code
        ,e.doudi_short_play_code
        ,b.pay_total_cnt
        ,b.pay_total_amt
        ,b.max_pay_amt   
        ,f.login_total_cnt      
        ,if(h.user_id is not null,1,0)   active_day_total_cnt  
        ,b.fst_pay_amt                 
        ,b.lst_pay_amt       
        ,g.short_play_code 
        ,now()     etl_tm
    from  dim.dim_user_account_view  a 
    left join (
                        select 
                            user_id
                            ,sum(dollar) pay_total_amt
                            ,max(dollar) max_pay_amt
                            ,sum(if(order_status = 2 or status = 1,1,0))  pay_total_cnt
                            ,max(if((order_status = 2 or status = 1) and fst_pay_rnk = 1,dollar,null)) fst_pay_amt           
                            ,max(if((order_status = 2 or status = 1) and lst_pay_rnk = 1,dollar,null)) lst_pay_amt           
                        from  (
                            select *
                                ,row_number() over(partition by user_id,if(order_status = 2 or status = 1,1,0) order by pay_time asc )  fst_pay_rnk
                                ,row_number() over(partition by user_id,if(order_status = 2 or status = 1,1,0) order by pay_time desc)  lst_pay_rnk
                            from (
                                select 
                                    user_id,dollar,pay_time,order_status, null status
                                from dwd.dwd_trade_bs_order_view
                                where dt = '${date_var}' and order_status in (2,5)

                                union all 

                                select  
                                    user_id,real_dollar,pay_time,null order_status,status 
                                from dwd.dwd_trade_subscription_user_view
                                where dt = '${date_var}' and status in (1,2,5)
                            ) t1
                        ) t2 
                        group by 1
                    ) b  on a.user_id = b.user_id
                    left join (
                        
                        select 
                            user_id
                            ,max(subscrible_type)   subscrible_type
                            ,max(end_time_real)     end_time_real
                        from   (
                            select
                                user_id
                                ,case max(split(sku_id,'.')[6]) when 'week' then 5
                                                            when 'month' then 6
                                                            when 'year' then 7
                                                            else null end subscrible_type
                                ,max(end_time_real)        end_time_real
                            from dwd.dwd_trade_subscription_user_view
                            where  '${date_var}' between to_date(start_time) and to_date(end_time_real) and date_sub('${date_var}',1) not between to_date(start_time) and to_date(end_time_real)
                            group by 1

                            union all 

                            select
                                user_id
                                ,null subscrible_type
                                ,null end_time_real
                            from dwd.dwd_trade_subscription_user_view
                            where   '${date_var}' not between to_date(start_time) and to_date(end_time_real) and date_sub('${date_var}',1) between to_date(start_time) and to_date(end_time_real)
                            group by 1
                        )  t
                        group by 1

                    ) c on a.user_id = c.user_id
                    left join (
                        select  user_id, group_concat(short_play_code order by create_time desc nulls last) campaign_short_play_code 
                        from dwd.dwd_ad_bs_ad_match_view  
                        where dt = '${date_var}' and is_valid_report_v3 = 1
                        group by 1
                    ) d on a.user_id = d.user_id
                    left join (
                        select  user_id,group_concat(get_json_object(event_extra,'$.reel_id') order by server_time desc nulls last)  doudi_short_play_code 
                        from dwd.dwd_flow_app_event_all_view  
                        where dt = '${date_var}' and event_name =  'favorite_select_play_type' and get_json_object(event_extra,'$.final_reel_type') = 'default'
                        group by 1
                    ) e on a.user_id = e.user_id
                    left join (
                        select  user_id, sum(1)  login_total_cnt       
                        from dwd.dwd_flow_app_event_all_view  
                        where dt = '${date_var}' and event_name =  'account_login_result' and get_json_object(event_extra,'$.is_success') = 1
                        group by 1
                    ) f on a.user_id = f.user_id
                    left join (
                        select 
                            user_id,short_play_code
                        from  (
                            select user_id,short_play_code,sum(watch_cnt)    watch_cnt
                            from dwm.dwm_watch_user_reel_play_1d
                            where dt >= date_sub('${date_var}',2) and dt <= '${date_var}'
                            group by 1,2
                        ) t 
                        qualify row_number() over(partition by user_id order by watch_cnt desc) = 1
                    ) g on a.user_id = g.user_id
                    left join (
                        select distinct user_id 
                        from dwm.`dwm_user_wide_active_1d`
                        where dt = '${date_var}'
                    ) h on a.user_id = h.user_id
                where coalesce(b.user_id,c.user_id,d.user_id,e.user_id,f.user_id,g.user_id,h.user_id)  is not null  
) a 
left join (
    select 
        user_id
        ,is_pay_user
        ,subscrible_type
        ,subscribe_end_tm 
        ,is_online
        ,campaign_short_play_code
        ,doudi_short_play_code
        ,pay_total_cnt
        ,pay_total_amt
        ,max_pay_amt
        ,login_total_cnt
        ,active_day_total_cnt
        ,fst_pay_amt
        ,lst_pay_amt
    from ads.ads_personalize_content_meta_1d
    where dt <=  date_sub('${date_var}',1) and dt >= '2025-04-19'
    qualify row_number() over(partition by user_id order by dt desc) = 1
) b on a.user_id = b.user_id
left join dim.dim_user_account_view c on a.user_id = c.user_id

