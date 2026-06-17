insert overwrite table ads.ads_bi_main_process_ab_charge partition (dt='${date_var}')
with main as (
    select dt, platform, level_type, level_num, app_version, user_id
    from(
        select dt, platform, level_types[idx] as level_type, level_nums[idx] as level_num, app_version, user_id
        from(
            select dt,coalesce(platform,'') as platform,split(coalesce(level_type,''),',') as level_types, split(coalesce(level_num,''),',') as level_nums,
            coalesce(app_version,'') as app_version,user_id
            from dwm.dwm_user_wide_active_1d
            where dt>='2025-07-15' and dt='${date_var}' and event_name='app_start'
                and ((platform=1 and level_type rlike 'and_unlock_test') or (platform=2 and level_type rlike 'ios_unlock_test'))
            group by 1,2,3,4,5,6
        ) main_t1 lateral view posexplode(level_types) as idx,level_type
        group by 1,2,3,4,5,6
    ) main_t2
    where level_type in('and_unlock_test','ios_unlock_test')
),pay as (
    select dt,user_id,platform,app_version,level_type,level_num,sum(pay_amt) as pay_amt
    from (
    select dt,type,user_id,platform,app_version,level_types[idx] as level_type, level_nums[idx] as level_num,pay_amt
        from(
            select a1.dt,a1.type,a1.user_id,a1.platform,a1.app_version,split(a2.level_type,',') as level_types,split(a2.level_num,',') as level_nums,
                   a1.pay_amt
            from(
                select dt,1 as type,order_no,user_id,platform,app_version,dollar as pay_amt
                from dwd.dwd_trade_bs_order_view
                where dt>='2025-07-15' and dt='${date_var}' and order_status in(2,5)
                union all
                select dt,2 as type,order_no,user_id,platform,app_version,real_dollar as pay_amt
                from dwd.dwd_trade_subscription_user_view
                where dt>='2025-07-15' and dt='${date_var}' and status in(1,2,5)
            )a1
            left join(
                select dt, order_no, level_type,level_num
                from(
                    select dt,order_no,level_type,level_num,row_number() over(partition by order_no order by lst_tm desc) rn
                    from dwm.dwm_trade_user_pay_success_1d
                    where dt>='2025-07-15' and dt='${date_var}'
                )pay1
                where rn=1
            )a2 on a1.order_no =a2.order_no
        )pay_t1 lateral view posexplode(level_types) as idx,level_type
    ) pay_t2
    where level_type in('and_unlock_test','ios_unlock_test')
    group by 1,2,3,4,5,6
),retention as (
    select main.dt,main.platform, main.level_type,main.level_num, main.app_version,
           bitmap_agg(if(datediff(ac.dt,main.dt)=1,main.user_id,null)) retention_1d
    from main
    left join(
        select dt,user_id
        from dwm.dwm_user_wide_active_1d
        where dt>='2025-07-15' and dt>='${date_var}' and dt<=date_add('${date_var}',1) and event_name in('app_start','app_launch','interactive')
        group by 1,2
    )ac on main.dt<=ac.dt and main.user_id=ac.user_id
    group by 1,2,3,4,5
)
select md5(concat_ws('_',a.platform,a.level_type,a.level_num,a.app_version)) as md5_key,
       a.platform,
       a.level_type,
       a.level_num,
       a.app_version,
       a.dau,
       a.pay_unt,
       a.pay_amt,
       a.play_unt,
       a.recharge_show_unt,
       retention.retention_1d,
       current_timestamp() as etl_tm
from(
    select main.dt, main.platform,main.level_type, main.level_num, main.app_version,
           bitmap_agg(main.user_id) as dau,
           bitmap_agg(pay.user_id) as pay_unt,
           sum(pay.pay_amt) as pay_amt,
           bitmap_agg(play.user_id) as play_unt,
           bitmap_agg(recharge_show.user_id) as recharge_show_unt
    from main
    left join pay on main.dt=pay.dt and main.user_id=pay.user_id and main.platform=pay.platform and main.level_type=pay.level_type and main.level_num=pay.level_num and main.app_version=pay.app_version
    left join(
        select dt, user_id, platform, level_types[idx] as level_type, level_nums[idx] as level_num, app_version
        from(
            select dt,user_id,platform,split(level_type,',') as level_types,split(level_num,',') as level_nums,app_version
            from dwm.dwm_watch_user_reel_play_1d
            where dt>='2025-07-15' and dt='${date_var}'
            group by 1,2,3,4,5,6
        ) play_t1 lateral view posexplode(level_types) as idx,level_type
        group by 1,2,3,4,5,6
    )play on main.dt=play.dt and main.user_id=play.user_id and main.platform=play.platform and main.level_type=play.level_type and main.level_num=play.level_num and main.app_version=play.app_version
    left join(
        select dt, user_id, platform, level_types[idx] as level_type, level_nums[idx] as level_num, app_version
        from(
            select dt,user_id,platform,split(level_type,',') as level_types,split(level_num,',') as level_nums,app_version
            from dwm.dwm_trade_user_recharge_show_1d
            where dt>='2025-07-15' and dt='${date_var}' and event_name='recharge_show'
            group by 1,2,3,4,5,6
        )recharge_show_t1 lateral view posexplode(level_types) as idx,level_type
        group by 1,2,3,4,5,6
    )recharge_show on main.dt=recharge_show.dt and main.user_id=recharge_show.user_id and main.platform=recharge_show.platform
         and main.level_type=recharge_show.level_type and main.level_num=recharge_show.level_num and main.app_version=recharge_show.app_version
    group by 1,2,3,4,5
) a
left join retention on a.dt=retention.dt and a.platform=retention.platform and a.level_type=retention.level_type and a.level_num=retention.level_num and a.app_version=retention.app_version;