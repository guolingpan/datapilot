-- 每日脚本
insert overwrite ads.ads_bi_short_play_retention_1d partition(dt='${date_var}')
with pay as (
    select dt,if(datediff(dt,reg_tm)=0,1,0) as is_new,ifnull(country_code,'') as country_code,ifnull(platform,-99) as platform,
           ifnull(app_language,'') as app_language,ifnull(short_play_code,-99) as short_play_code,
           bitmap_agg(user_id) as pay_unt,
           sum(pay_amt)        as pay_amt,
           bitmap_agg(if(type=1,user_id,null)) as order_unt,
           sum(if(type=1,pay_amt,0)) as order_amt,
           bitmap_agg(if(type=2,user_id,null)) as sub_unt,
           sum(if(type=2,pay_amt,0)) as sub_amt
    from(
        select dt,1 as type,a.user_id,a.country_code,a.platform,a.app_language,b.short_play_code,reg_tm,pay_amt
        from dwm.dwm_trade_user_order_1d a
        left join dim.dim_short_play_id_info b on a.short_play_id=b.short_play_id
        where dt='${date_var}' and order_status in(2,5)
        union all
        select date(dt) as dt,2 as type,user_id,country_code,platform,app_language,short_play_code,reg_tm,pay_amt
        from dwm.dwm_trade_user_subscribe_1d
        where dt='${date_var}' and status in(1,2,5)
    )a1
    group by 1,2,3,4,5,6
)
select t1.dt,t1.is_new,t1.country_code,t1.platform,t1.app_language,t1.short_play_code,
    sp.short_play_name,sp.short_play_name_alias,sp.short_play_type,sp.class_id,sp.sub_class_id,sp.class_name,sp.sub_class_name,
    sp.label_id,sp.label_name,sp.total_episodes,sp.pub_time,
    t1.watch_unt,
    t1.eff_watch_unt,
    t1.watch_duration,
    t1.eff_watch_duration,
    t1.end_episode_watch_unt as complete_unt,
    t1.fst_episode_watch_unt,
    t1.fst_eff_episode_watch_unt,
    t1.episode_2_watch_unt,
    t1.episode_3_watch_unt,
    t1.episode_10_watch_unt,
    t1.episode_20_watch_unt,
    t1.episode_30_watch_unt,
    t1.episode_40_watch_unt,
    t1.episode_50_watch_unt,
    t1.episode_60_watch_unt,
    t1.episode_70_watch_unt,
    t1.episode_80_watch_unt,
    t1.episode_90_watch_unt,
    t1.episode_more100_watch_unt,
    t1.pay_unt,
    t1.pay_amt,
    t1.order_unt,
    t1.order_amt,
    t1.sub_unt,
    t1.sub_amt,
    now() as etl_tm
from(
select coalesce(a.dt,b.dt) as dt,
       coalesce(a.is_new,b.is_new) as is_new,
       coalesce(a.country_code,b.country_code) as country_code,
       coalesce(a.platform,b.platform) as platform,
       coalesce(a.app_language,b.app_language) as app_language,
       coalesce(a.short_play_code,b.short_play_code) as short_play_code,
       watch_unt,eff_watch_unt,fst_episode_watch_unt,fst_eff_episode_watch_unt,
       episode_2_watch_unt,episode_3_watch_unt,episode_10_watch_unt,episode_20_watch_unt,episode_30_watch_unt,episode_40_watch_unt,
       episode_50_watch_unt,episode_60_watch_unt,episode_70_watch_unt,episode_80_watch_unt,episode_90_watch_unt,episode_more100_watch_unt,
       end_episode_watch_unt,end_eff_episode_watch_unt,watch_cnt,watch_duration,eff_watch_duration,
       pay_unt,pay_amt,order_unt,order_amt,sub_unt,sub_amt
from(
    select a.dt,if(datediff(dt,reg_tm)=0,1,0) as is_new,ifnull(a.country_code,'') as country_code,ifnull(a.platform,-99) as platform,
           ifnull(a.app_language,'') as app_language,ifnull(a.short_play_code,-99) as short_play_code,
           bitmap_union(to_bitmap(a.user_id)) as watch_unt,
           bitmap_union(if(a.eff_watch_cnt>0,to_bitmap(a.user_id),null)) as eff_watch_unt,
           bitmap_union(if(a.episode=1,to_bitmap(a.user_id),null)) as fst_episode_watch_unt,
           bitmap_union(if(a.eff_watch_cnt>0 and a.episode=1,to_bitmap(a.user_id),null)) as fst_eff_episode_watch_unt,
           bitmap_union(if(a.episode=2,to_bitmap(a.user_id),null)) as episode_2_watch_unt,
           bitmap_union(if(a.episode=3,to_bitmap(a.user_id),null)) as episode_3_watch_unt,
           bitmap_union(if(a.episode=10,to_bitmap(a.user_id),null)) as episode_10_watch_unt,
           bitmap_union(if(a.episode=20,to_bitmap(a.user_id),null)) as episode_20_watch_unt,
           bitmap_union(if(a.episode=30,to_bitmap(a.user_id),null)) as episode_30_watch_unt,
           bitmap_union(if(a.episode=40,to_bitmap(a.user_id),null)) as episode_40_watch_unt,
           bitmap_union(if(a.episode=50,to_bitmap(a.user_id),null)) as episode_50_watch_unt,
           bitmap_union(if(a.episode=60,to_bitmap(a.user_id),null)) as episode_60_watch_unt,
           bitmap_union(if(a.episode=70,to_bitmap(a.user_id),null)) as episode_70_watch_unt,
           bitmap_union(if(a.episode=80,to_bitmap(a.user_id),null)) as episode_80_watch_unt,
           bitmap_union(if(a.episode=90,to_bitmap(a.user_id),null)) as episode_90_watch_unt,
           bitmap_union(if(a.episode>=100,to_bitmap(a.user_id),null)) as episode_more100_watch_unt,
           bitmap_union(if(a.episode=b.total_episodes,to_bitmap(a.user_id),null)) as end_episode_watch_unt,
           bitmap_union(if(a.eff_watch_cnt>0 and a.episode=b.total_episodes,to_bitmap(a.user_id),null)) as end_eff_episode_watch_unt,
           count(1) as watch_cnt,
           sum(watch_times) as watch_duration,
           sum(eff_watch_times) as eff_watch_duration
    from dwm.dwm_watch_user_play_time_real_1d a
    left join dim.dim_short_play_id_info b on a.short_play_code=b.short_play_code
    where a.dt='${date_var}'
    group by 1,2,3,4,5,6
)a
full join pay b on a.dt=b.dt and a.is_new =b.is_new and a.country_code=b.country_code and a.platform=b.platform
    and a.app_language=b.app_language and a.short_play_code=b.short_play_code
)t1 left join dim.dim_short_play_id_info sp on t1.short_play_code=sp.short_play_code;