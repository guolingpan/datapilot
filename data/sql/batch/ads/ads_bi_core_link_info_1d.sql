insert overwrite table  ads.ads_bi_core_link_info_1d partition(dt = '${date_var}')

with res as (

        select
        case when new_user_id is not null then 1
            when  match_id    is not null then 2
            else  3     end                                                    user_flag
        ,ifnull(a.platform,'other')                                            platform
        ,ifnull(a.country_code,'other')                                        country_code
        ,ifnull(a.app_version,'other')                                         app_version
        ,ifnull(a.app_language,'other')                                        app_language
        ,ifnull(b.channel,'other')                                             channel
        ,default.bitmap_agg(a.user_id)                                         launch_unt
        ,default.bitmap_agg(c.user_id)                                         watch_unt
        ,default.bitmap_agg(d.user_id)                                         eff_watch_unt
        ,sum(d.episode_cnt)                                                    eff_episode_cnt
        ,sum(d.eff_watch_times)                                                eff_watch_times
        ,default.bitmap_agg(e.user_id)                                         recharge_show_unt
        ,sum(e.recharge_show_cnt)                                              recharge_show_cnt
        ,default.bitmap_agg(if(f.order_create_cnt > 0,f.user_id,null))         order_create_unt
        ,sum(f.order_create_cnt)                                               order_create_cnt

        ,default.bitmap_agg(if(f.order_create_fail_cnt   > 0,f.user_id,null))  order_create_fail_cnt_unt
        ,sum(f.order_create_fail_cnt)                                          order_create_fail_cnt_cnt

        ,default.bitmap_agg(if(f.order_create_cancel_cnt > 0,f.user_id,null))  order_create_cancel_cnt_unt
        ,sum(f.order_create_cancel_cnt)                                        order_create_cancel_cnt_cnt

        ,default.bitmap_agg(g.user_id)                                         episode_unlock_ad_success_unt
        ,sum(g.episode_unlock_ad_success_cnt)                                  episode_unlock_ad_success_cnt

        ,default.bitmap_agg(h.user_id)                                         episode_unlock_success_unt
        ,sum(h.episode_unlock_success_cnt)                                     episode_unlock_success_cnt

        ,default.bitmap_agg(i.user_id)                                         pay_success_unt

        ,default.bitmap_agg(j.user_id)                                         order_unt
        ,sum(j.pay_amt)                                                        order_amt

        ,default.bitmap_agg(k.user_id)                                         subscribe_unt
        ,sum(k.pay_amt)                                                        subscribe_amt


        ,default.bitmap_agg(ifnull(j.user_id,k.user_id))                       pay_unt
        ,ifnull(sum(j.pay_amt),0)
            + ifnull(sum(k.pay_amt),0)
            + ifnull(sum(l.ecpm),0)                                            all_income_amt


        ,default.bitmap_agg(m.user_id)                                         immersion_recharge_show_unt

        from (
        select   w1.*
                ,w2.user_id  new_user_id
                ,w2.match_id
        from  (
                select *,
                row_number() over(partition by user_id order by lst_tm desc) rnk
                from  dwm.dwm_user_wide_active_1d
                where event_name in ('app_launch', 'app_start','interactive') and dt =  '${date_var}'
        ) w1
        left join  ads.`ads_wide_user_create_v3_1d`  w2 on w1.dt = w2.dt and w1.user_id = coalesce(w2.user_id,w2.match_id)
        where rnk = 1
        ) a
        left join  (

            select
                w1.user_id
                ,w2.channel
            from (
                select
                user_id
                ,campaign_id
                from (
                    select *,
                    row_number() over(partition by user_id order by create_time desc) rnk
                    from  dwd.dwd_ad_bs_ad_match_view where   dt= '${date_var}'
                    and  campaign_id is not null  and campaign_id!=''  and is_valid_report_v3 = 1
                ) t
                where rnk = 1
            ) w1
            left join dim.dim_mg_campaign_info_view w2 on  w1.campaign_id = w2.campaign_id

        ) b on a.user_id = b.user_id

        left join (
        select  distinct  user_id
        from dwm.dwm_watch_user_reel_play_1d
        where  dt= '${date_var}'
        ) c on a.user_id = c.user_id
        left join (
        select
            user_id
            ,count(distinct concat_ws('-',short_play_code,episode)) episode_cnt
            ,sum(eff_watch_times)                                   eff_watch_times
        from dwm.dwm_watch_user_play_time_real_1d
        where  dt= '${date_var}' and eff_watch_cnt > 0
                group by 1
        ) d on a.user_id = d.user_id

        left join (
        select
            user_id
            ,sum(recharge_show_cnt) recharge_show_cnt
        from dwm.dwm_trade_user_recharge_show_1d
        where  dt= '${date_var}' and event_name = 'recharge_show'
                group by 1
        ) e on a.user_id = e.user_id

        left join (
        select
            user_id
            ,sum(order_create_cnt)        order_create_cnt
            ,sum(order_create_fail_cnt)   order_create_fail_cnt
            ,sum(order_create_cancel_cnt) order_create_cancel_cnt
        from dwm.dwm_trade_wide_order_create_info_1d
        where  dt= '${date_var}'
                group by 1
        ) f on a.user_id = f.user_id
        left join (
        select
            user_id
            ,sum(unlock_cnt) episode_unlock_ad_success_cnt
        from dwm.dwm_csum_user_episode_unlock_ad_success_1d
        where  dt= '${date_var}'
                group by 1
        ) g on a.user_id = g.user_id
        left join (
        select
            user_id
            ,sum(unlock_cnt) episode_unlock_success_cnt
        from dwm.dwm_csum_user_episode_unlock_success_1d
        where  dt= '${date_var}'
                group by 1
        ) h on a.user_id = h.user_id
        left join (
        select  distinct  user_id
        from dwm.dwm_trade_user_pay_success_1d
        where  dt= '${date_var}'
        ) i on a.user_id = i.user_id
        left join (
        select user_id,sum(pay_amt)  pay_amt
        from dwm.dwm_trade_user_order_1d
        where  dt= '${date_var}' and order_status in (2,5)
        group by 1
        ) j on a.user_id = j.user_id
        left join (
        select user_id,sum(pay_amt)  pay_amt
        from dwm.dwm_trade_user_subscribe_1d
        where  dt= '${date_var}' and status in (1,2,5)
        group by 1
        ) k on a.user_id = k.user_id
        left join (
        select user_id,sum(ecpm)  ecpm
        from dwm.dwm_ad_user_ad_revenue_1d
        where  dt= '${date_var}'
        group by 1
        ) l on a.user_id = l.user_id
        left join (
            select 
              distinct user_id
            from  dwm.dwm_trade_user_recharge_show_1d
            where dt = '${date_var}' and short_play_code <> 0

        ) m on a.user_id = m.user_id

        group by 1,2,3,4,5,6

)





select
md5(concat_ws('-',user_flag, platform, country_code, app_version, app_language, channel))   md5_key
,if(user_flag in (1,2),1,2) user_type
,1 is_v3
,*
from  res

union all

select
md5(concat_ws('-',user_flag, platform, country_code, app_version, app_language, channel))   md5_key
,if(user_flag in (1),1,2)   user_type
,0 is_v3
,*
from  res