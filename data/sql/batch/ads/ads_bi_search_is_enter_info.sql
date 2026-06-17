insert overwrite table ads.ads_bi_search_is_enter_info partition (dt='${date_var}')
with main as(
    select dt,coalesce(platform,-99) as platform,coalesce(app_version,-99) as app_version,
           case
               when is_enter=1 and is_not_enter=0 then '进入搜索剧'
               when is_enter=1 and is_not_enter=1 then '混合'
               else '进入非搜索剧' end as enter_type,
           user_id
    from (
        select dt, platform, app_version, user_id,
               max(if(page_from in('search_result','search_recommend','all_search'),1,0)) as is_enter,
               max(if(page_from in('search_result','search_recommend','all_search'),0,1)) as is_not_enter
        from dwm.dwm_watch_user_enter_reel_play_1d
        where dt='${date_var}' and dt>='2025-07-12' -- 7.12之后才会有数据
        group by 1, 2, 3, 4
    )t1
),watch as (
    select dt,platform,app_version,user_id,
           count(distinct concat_ws('_',short_play_code,episode)) as spep_cnt,sum(watch_times) as watch_times
    from dwm.dwm_watch_user_play_time_real_1d
    where dt='${date_var}'
    group by 1,2,3,4
),income as (
    select dt,platform,app_version,user_id,sum(order_amt) order_amt,sum(sub_amt) as sub_amt,sum(ad_amt) as ad_amt
    from (
        select dt,platform,app_version,user_id,pay_amt as order_amt,0 as sub_amt,0 as ad_amt
        from dwm.dwm_trade_user_order_1d
        where dt='${date_var}' and order_status in (2,5)
        union all
        select dt,platform,app_version,user_id,0 as order_amt,pay_amt as sub_amt,0 as ad_amt
        from dwm.dwm_trade_user_subscribe_1d
        where dt='${date_var}' and status in (1,2,5)
        union all
        select dt,platform,app_version,user_id,0 as order_amt,0 as sub_amt,ecpm as ad_amt
        from dwm.dwm_ad_user_ad_impressions_1d
        where dt='${date_var}'
    ) p
    group  by 1,2,3,4
),retention as (
    select main.dt, main.platform,main.app_version,main.enter_type,
           bitmap_agg(main.user_id) as unt,
           bitmap_agg(if(datediff(ac.dt,main.dt)=1,main.user_id,null)) retention_1d
    from main
    left join(
        select dt,platform,app_version,user_id
        from dwm.dwm_user_wide_active_1d
        where dt>='${date_var}' and dt<=date_add('${date_var}',1)
        group by 1,2,3,4
    )ac on main.dt<=ac.dt and main.user_id=ac.user_id
    group by 1,2,3,4
)
select a.platform,
       a.app_version,
       a.enter_type,
       a.unt,
       retention.retention_1d,
       a.spep_cnt,
       a.watch_times,
       a.pay_amt,
       a.ad_amt,
       current_timestamp() as etl_tm
from (
    select main.dt, coalesce(main.platform,'') as platform,coalesce(main.app_version,'') as app_version, main.enter_type,
           bitmap_agg(main.user_id) as unt,sum(watch.spep_cnt) as spep_cnt,sum(watch.watch_times) as watch_times,
           ifnull(sum(income.order_amt),0)+ifnull(sum(income.sub_amt),0) as pay_amt,
           sum(income.ad_amt) as ad_amt
    from main
    left join watch on main.dt=watch.dt and main.platform=watch.platform and main.app_version=watch.app_version and main.user_id=watch.user_id
    left join income on main.dt=income.dt and main.platform=income.platform and main.app_version=income.app_version and main.user_id=income.user_id
    group by 1,2,3,4
)a
left join retention on a.dt=retention.dt and a.platform=retention.platform and a.app_version=retention.app_version and a.enter_type=retention.enter_type;