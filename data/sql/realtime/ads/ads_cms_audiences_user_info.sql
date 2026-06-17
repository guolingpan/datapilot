insert into ads.ads_cms_audiences_user_info (dt,user_id,country_code,app_language,time_zone,platform,model,app_version,os_version,channel,user_id_tail,reg_tm,lst_active_tm,
       pay_amt_td,recharge_show,unlock_pop_cnt,inapp_cnt_td,inapp_cnt,inapp_cnt7,inapp_cnt30,inapp_amt_td,inapp_amt,inapp_amt7,
       sub_status,sub_type,sub_type_30,renew_status,sub_cnt_td,sub_cnt30,sub_amt_td,sub_end_time,week_sub_end_time,month_sub_end_time,
       order_cancel_cnt,unlockbox_order_cancel_cnt,bonus,coins,tokens,continue_obtain_bonus_days30,continue_sign_days30,continue_watch_ad_days30,ad_bonus,
       continue_obtain_bonus_days7,incentive_ad_cnt_yesterday,incentive_ad_cnt_3,incentive_ad_cnt_7,incentive_ad_cnt_30,
       incentive_ad_cnt_td,continue_watch_days_30,ad_unlock_cnt,continue_watch_ad_days7,match_short_play_id,watch_short_play_ids,
       pay_short_play_ids,lst_watch_short_play_id,watch_sps,eff_watch_sps,watch_total_epis_nums,sub_class_id,sub_class_ids,label_id,
       campaign_name,watch_sp_epis,etl_tm)
with continue_t1 as (
    -- 30天内连续签到天数
    select user_id,1 as type,max(continue_day30) as max_continue_day30,null as max_continue_day7
    from(
        select user_id,flag,count(1) as continue_day30
        from(
            select user_id,date_sub(dt,interval row_number() over(partition by user_id order by dt) day ) as flag,dt
            from(
                select date(create_time) as dt,user_id
                from dwd.dwd_grant_bs_bonus_record_view
                where create_time>=date_sub('${date_var}',interval 30 day ) and create_time<date_add('${date_var}',interval 1 day )
                     and source in(2,4,31)-- 签到
                group by 1,2
            )t1
        )t2
        group by 1,2
    )t3
    group by 1,2
    union all
    -- 30天内连续观看广告天数
    select user_id,2 as type,max(continue_day30) as max_continue_day30,max(continue_day7) max_continue_day7
    from(
        select user_id,flag,count(1) as continue_day30,count(if(dt>=date_sub('${date_var}',interval 7 day ),1,null)) as continue_day7
        from(
            select user_id,date_sub(dt,interval row_number() over(partition by user_id order by dt) day ) as flag,dt
            from(
                select date(create_time) as dt,user_id
                from dwd.dwd_grant_bs_bonus_record_view
                where create_time>=date_sub('${date_var}',interval 30 day ) and create_time<date_add('${date_var}',interval 1 day )
                     and source in(1,4,7)-- 广告
                group by 1,2
            )t1
        )t2
        group by 1,2
    )t3
    group by 1,2
    union all
    -- 30天内获得bonus天数
    select user_id,3 as type,max(continue_day30) as max_continue_day30,max(continue_day7) as max_continue_day7
    from(
        select user_id,flag,count(1) as continue_day30,count(if(dt>=date_sub('${date_var}',interval 7 day ),1,null)) as continue_day7
        from(
            select user_id,date_sub(dt,interval row_number() over(partition by user_id order by dt) day ) as flag,dt
            from(
                select date(create_time) as dt,user_id
                from dwd.dwd_grant_bs_bonus_record_view
                where create_time>=date_sub('${date_var}',interval 30 day ) and create_time<date_add('${date_var}',interval 1 day )
                     and is_add=1 and gold_type=2
                group by 1,2
            )t1
        )t2
        group by 1,2
    )t3
    group by 1,2
),reel_play as (
    select user_id,max(continue_day30) as max_continue_day30
    from(
        select user_id,flag,count(1) as continue_day30
        from(
            select user_id,date_sub(dt,interval row_number() over(partition by user_id order by dt) day ) as flag,dt
            from(
                select dt,user_id
                from dwm.dwm_watch_user_reel_play_1d
                where dt>=date_sub('${date_var}',interval 30 day ) and dt<='${date_var}'
                group by 1,2
            )t1
        )t2
        group by 1,2
    )t3
    group by 1
),ad_impressions as (
    select user_id,sum(show_cnt) as show_cnt
    from dwm.dwm_ad_user_ad_impressions_1d
    where dt='${date_var}' and type='rewards'
    group by 1
),episode_unlock_success as (
    select user_id,sum(unlock_cnt) as unlock_cnt
    from dwm.dwm_csum_user_episode_unlock_success_1d
    where dt='${date_var}'
    group by 1
),recharege_show as (
    select user_id,sum(recharge_show_cnt) as recharge_show_cnt,sum(if(scene='ads_coins',recharge_show_cnt,null)) as unlock_pop_cnt
    from dwm.dwm_trade_user_recharge_show_1d
    where dt='${date_var}'
    group by 1
),order_cancel as (
    select user_id,max(order_cancel_cnt) as order_cancel_cnt,max(unlockbox_order_cancel_cnt) as unlockbox_order_cancel_cnt
    from(
        select user_id,sum(order_create_cancel_cnt) as order_cancel_cnt,0 as unlockbox_order_cancel_cnt
        from dwm.dwm_trade_wide_order_create_info_1d
        where dt='${date_var}'
        group by 1
        union all
        select user_id,0 as order_create_cancel_cnt,count(1) as unlockbox_order_cancel_cnt
        from(
            select dt,user_id,row_number() over(partition by dt,event_id,event_name order by server_time desc) rn
            from dwd.dwd_flow_app_event_all_view
            where dt='${date_var}' and event_name in ('unlockbox_order_create_cancel')
                 and user_id is not null
        )t1
        where rn=1
        group by 1
    )t2
    group by 1
),incentive as (
    -- 激励广告曝光
    select user_id, max(incentive_ad_cnt_yesterday) as incentive_ad_cnt_yesterday, max(ad_total_times) as ad_total_times,
           max(ad3_day_times) as ad3_day_times,
           max(ad7_day_times) as ad7_day_times, max(ad30_day_times) as ad30_day_times
    from(
        select user_id, 0 as incentive_ad_cnt_yesterday,ad_total_times, ad3_day_times, ad7_day_times, ad30_day_times
        from(
            select user_id,ad_total_times,ad3_day_times,ad7_day_times,ad30_day_times,
                   row_number() over (partition by user_id order by dt desc) rn
            from dwd.dwd_ad_incentive_ad_view
            where is_last=1
        )t1
        where rn=1
        union all
        select user_id,max(ad_today_times) as incentive_ad_cnt_yesterday,0 as ad_total_times, 0 as ad3_day_times, 0 as ad7_day_times, 0 as ad30_day_times
        from dwd.dwd_ad_incentive_ad_view
        where dt=date_sub('${date_var}',interval 1 day)
        group by 1
    )t2
    group by 1
),watch as (
    select user_id,lst_watch_short_play_id,sum(watched_max_episode_num) as watch_total_epis_nums,bitmap_agg(short_play_id) as watch_short_play_ids,
       count(distinct if(dt='${date_var}',short_play_id,null)) as watch_sps,count(distinct if(dt='${date_var}' and watched_max_episode_num>=4,short_play_id,null)) as eff_watch_sps,
       map_from_arrays(array_agg(short_play_id order by short_play_id),array_agg(watched_max_episode_num order by short_play_id)) as watch_sp_epis,
       now() as etl_tm
    from(
        select user_id, lst_watch_short_play_id, drama_id, short_play_id, dt, watched_max_episode_num,
               row_number() over (partition by user_id order by short_play_id) as sp_rn
        from(
            select user_id,
                   last_value(short_play_id) over (partition by user_id order by last_watch_time,id rows between unbounded preceding and unbounded following) as lst_watch_short_play_id,
                   drama_id,short_play_id,dt,watched_max_episode_num,
                   row_number() over (partition by user_id,short_play_id order by dt desc) rn2
            from(
                select user_id,drama_id,last_watch_time,short_play_id,dt,id,watched_max_episode_num,
                       row_number() over (partition by id order by dt desc) rn
                from dwd.dwd_watch_user_watch_history_view
            )t1
            where rn=1
        )t2
        where rn2=1
    )t3
    group by 1,2
),inapp as (
    select user_id,
           count(if(dt='${date_var}',1,null)) as inapp_cnt,
           count(if(dt>=date_sub('${date_var}',interval 7 day ),1,null)) as inapp_cnt7,
           count(if(dt>=date_sub('${date_var}',interval 30 day ),1,null)) as inapp_cnt30,
           count(1) as inapp_cnt_td,
           sum(dollar) as inapp_amt_td,
           sum(if(dt='${date_var}',dollar,0)) as inapp_amt,
           sum(if(dt>=date_sub('${date_var}',interval 7 day ),dollar,0)) as inapp_amt7,
           bitmap_agg(short_play_id) as inapp_short_play_id_td
    from dwd.dwd_trade_bs_order_view
    where order_status in(2,5)
    group by 1
),sub as (
    select user_id,
           max(if(t1.status=1 and date(t1.end_time)>='${date_var}',1,0)) as sub_status,
           max(lst_sub_type) as lst_sub_type,
           bitmap_to_string(bitmap_agg(if(t1.status=1 and date(t1.end_time)>=date_sub('${date_var}',interval 30 day ),duration,null))) as sub_type_30,
           count(1) as sub_cnt_td,
           count(if(create_time>=date_sub('${date_var}',interval 30 day),1,null)) as sub_cnt30,
           sum(real_dollar) as sub_amt_td,
           bitmap_agg(short_play_id) as sub_short_play_id_td,
           max(if(t1.status=1,end_time,null)) as sub_end_time,
           max(if(t1.status=1 and duration=7,end_time,null)) as week_sub_end_time,
           max(if(t1.status=1 and duration=31,end_time,null)) as month_sub_end_time
    from(
        select a.user_id,a.status,a.start_time,a.end_time,a.create_time,real_dollar,short_play_id,b.duration,
               last_value(b.duration) over (partition by user_id order by end_time,id rows between unbounded preceding and unbounded following) as lst_sub_type
        from dwd.dwd_trade_subscription_user_view a
        left join dim.dim_sub_product_info_view b on a.product_id=b.product_id
        where status in(1,2,5)
    )t1
    group by 1
),short_play_class as (
    select ifnull(b.short_play_code,'') as short_play_code,array_distinct(array_agg(a.class_id order by a.class_id)) as sub_class_ids
    from dim.dim_mg_short_play_class_view a
        left join dim.dim_short_play_id_info b on a.short_play_id=b.short_play_id
    group by 1
)
select '${date_var}' as dt,
       acc.user_id,
       active.country_code,
       active.app_language,
       cc.time_zone,
       active.platform,
       active.model,
       active.app_version,
       active.os_version,
       adm.channel,
       pmod(acc.user_id,10) as user_id_tail,
       acc.create_time as reg_tm,
       active.lst_active_tm,
       ifnull(inapp.inapp_amt_td,0)+ifnull(sub.sub_amt_td,0) as pay_amt_td,
       ifnull(recharege_show.recharge_show_cnt,0) as recharge_show,
       ifnull(recharege_show.unlock_pop_cnt,0) as unlock_pop_cnt,
       ifnull(inapp.inapp_cnt_td,0) as inapp_cnt_td,
       ifnull(inapp.inapp_cnt,0) as inapp_cnt,
       ifnull(inapp.inapp_cnt7,0) as inapp_cnt7,
       ifnull(inapp.inapp_cnt30,0) as inapp_cnt30,
       ifnull(inapp.inapp_amt_td,0) as inapp_amt_td,
       ifnull(inapp.inapp_amt,0) as inapp_amt,
       ifnull(inapp.inapp_amt7,0) as inapp_amt7,
       ifnull(sub.sub_status,0) as sub_status,
       ifnull(sub.lst_sub_type,0) as sub_type,
       sub.sub_type_30,
       ifnull(cf.renew_status,0) as renew_status,
       ifnull(sub.sub_cnt_td,0) as sub_cnt_td,
       ifnull(sub.sub_cnt30,0) as sub_cnt30,
       ifnull(sub.sub_amt_td,0) as sub_amt_td,
       sub.sub_end_time,
       sub.week_sub_end_time,
       sub.month_sub_end_time,
       ifnull(order_cancel.order_cancel_cnt,0) as order_cancel_cnt,
       ifnull(order_cancel.unlockbox_order_cancel_cnt,0) as unlockbox_order_cancel_cnt,
       ifnull(acc.bonus,0) as bonus,
       ifnull(acc.coins,0) as coins,
       ifnull(acc.bonus,0)+ifnull(acc.coins,0) as tokens,
       ifnull(ct3.max_continue_day30,0) as continue_obtain_bonus_days30,
       ifnull(ct1.max_continue_day30,0) as continue_sign_days30,
       ifnull(ct2.max_continue_day30,0) as continue_watch_ad_days30,
       ifnull(ad_impressions.show_cnt,0)-ifnull(episode_unlock_success.unlock_cnt,0) as ad_bonus,
       ifnull(ct3.max_continue_day7,0) as continue_obtain_bonus_days7,
       ifnull(incentive.incentive_ad_cnt_yesterday,0) as incentive_ad_cnt_yesterday,
       ifnull(incentive.ad3_day_times,0) as incentive_ad_cnt_3,
       ifnull(incentive.ad7_day_times,0) as incentive_ad_cnt_7,
       ifnull(incentive.ad30_day_times,0) as incentive_ad_cnt_30,
       ifnull(incentive.ad_total_times,0) as incentive_ad_cnt_td,
       ifnull(reel_play.max_continue_day30,0) as continue_watch_days_30,
       ifnull(episode_unlock_success.unlock_cnt,0) as ad_unlock_cnt,
       ifnull(ct2.max_continue_day7,0) as continue_watch_ad_days7,
       ifnull(sp.short_play_id,0) as match_short_play_id,
       watch.watch_short_play_ids,
       bitmap_andnot(bitmap_or(ifnull(inapp.inapp_short_play_id_td,to_bitmap(0)),ifnull(sub.sub_short_play_id_td,to_bitmap(0))),to_bitmap(0)) as pay_short_play_ids,
       ifnull(watch.lst_watch_short_play_id,0) as lst_watch_short_play_id,
       ifnull(watch.watch_sps,0) as watch_sps,
       ifnull(watch.eff_watch_sps,0) as eff_watch_sps,
       ifnull(watch.watch_total_epis_nums,0) as watch_total_epis_nums,
       ifnull(sp.sub_class_id,0) as sub_class_id,
       sp_class.sub_class_ids,
       sp.label_id,
       adm.campaign_name,
       watch.watch_sp_epis,
       now() as etl_tm
from dim.dim_user_account_view acc
left join continue_t1 ct1 on acc.user_id=ct1.user_id and ct1.type=1
left join continue_t1 ct2 on acc.user_id=ct2.user_id and ct2.type=2
left join continue_t1 ct3 on acc.user_id=ct3.user_id and ct3.type=3
left join ad_impressions on acc.user_id=ad_impressions.user_id
left join episode_unlock_success on acc.user_id=episode_unlock_success.user_id
left join recharege_show on acc.user_id=recharege_show.user_id
left join order_cancel on acc.user_id=order_cancel.user_id
left join incentive on acc.user_id=incentive.user_id
left join watch on acc.user_id=watch.user_id
left join reel_play on acc.user_id=reel_play.user_id
left join inapp on acc.user_id=inapp.user_id
left join sub on acc.user_id=sub.user_id
left join dws.dws_user_wide_active_td active on acc.user_id=active.user_id and active.dt='${date_var}'
left join dim.dim_bs_country_timezone_view cc on active.country_code=cc.abbr_name
left join dws.dws_ad_user_admatch_td adm on acc.user_id=adm.user_id and adm.dt='${date_var}'
left join dim.dim_bs_user_config_view cf on acc.user_id=cf.user_id
left join dim.dim_short_play_id_info sp on adm.short_play_code=sp.short_play_code
left join short_play_class sp_class on adm.short_play_code=sp_class.short_play_code;