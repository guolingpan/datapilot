insert overwrite ads.ads_wide_user_short_play_1d partition (dt='${date_var}')
with reel_play as(
    select a.dt,nvl(a.country_code,'') as country_code,nvl(a.platform,'') as platform,nvl(a.app_version,'') as app_version,
           nvl(a.app_language,'') as app_language,nvl(a.user_id,'') as user_id,a.reg_days,a.short_play_code,
           bitmap_agg(a.episode) as play_episodes,
           bitmap_agg(if(a.speed_level in(1.25,1.75,2),a.episode,null)) as speed_up_episodes,
           bitmap_agg(if(a.episode>lock_t.lock_begin,a.episode,null)) as pay_episodes,
           bitmap_agg(if(a.episode<=lock_t.lock_begin,a.episode,null)) as free_episodes,
           sum(if(a.episode=lock_t.lock_begin,a.watch_cnt,null)) as free_last_episode_cnt,
           sum(if(a.episode=(lock_t.lock_begin+1),a.watch_cnt,null)) as pay_first_episode_cnt
    from dwm.dwm_watch_user_reel_play_1d a
    left join(
        select nvl(sp.short_play_code,'') as short_play_code,nvl(country_code,'') as country_code,nvl(platform,'') as platform,
               min(lock_begin) as lock_begin
        from dim.dim_short_play_config_view c
        left join dim.dim_short_play_id_info sp on c.short_play_id=sp.short_play_id
        group by 1,2,3
    ) lock_t on a.short_play_code=lock_t.short_play_code and a.country_code=lock_t.country_code and a.platform=lock_t.platform
    where dt='${date_var}'
    group by 1,2,3,4,5,6,7,8
),play_time_real as (
    select dt,nvl(country_code,'') as country_code,nvl(platform,'') as platform,nvl(app_version,'') as app_version,
           nvl(app_language,'') as app_language,nvl(user_id,'') as user_id,reg_days,short_play_code,
           bitmap_agg(if(eff_watch_cnt>0 ,episode,null)) as eff_play_num,
           sum(watch_times) as watch_times,
           bitmap_agg(episode) as play_time_real_episodes
    from dwm.dwm_watch_user_play_time_real_1d
    where dt='${date_var}'
    group by 1,2,3,4,5,6,7,8
),playback_progress_track_1d as(
    select dt,nvl(country_code,'') as country_code,nvl(platform,'') as platform,nvl(app_version,'') as app_version,
           nvl(app_language,'') as app_language,nvl(user_id,'') as user_id,reg_days,short_play_code,
           bitmap_agg(if(watch_progress_percent>30 ,episode,null)) as more_than30_episodes,
           bitmap_agg(if(watch_progress_percent>60 ,episode,null)) as more_than60_episodes,
           bitmap_agg(if(watch_progress_percent>90 ,episode,null)) as more_than90_episodes,
           bitmap_agg(if(watch_progress_percent>95 ,episode,null)) as more_than95_episodes
    from dwm.dwm_watch_user_playback_progress_track_1d
    where dt='${date_var}'
    group by 1,2,3,4,5,6,7,8
),unlock_t as (
    select dt,country_code,platform,app_version,app_language,user_id,reg_days,short_play_code,
           bitmap_union(ad_unlock_episodes) as ad_unlock_episodes,bitmap_union(unlock_episodes) as unlock_episodes
    from(
        select dt,nvl(country_code,'') as country_code,nvl(platform,'') as platform,nvl(app_version,'') as app_version,
               app_language,user_id,reg_days,short_play_code,
               bitmap_agg(episode) as ad_unlock_episodes,
               null as unlock_episodes
        from dwm.dwm_csum_user_episode_unlock_ad_success_1d
        where dt='${date_var}'
        group by 1,2,3,4,5,6,7,8
        union all
        select dt,nvl(country_code,'') as country_code,nvl(platform,'') as platform,nvl(app_version,'') as app_version,
               app_language,user_id,reg_days,short_play_code,
               null as ad_unlock_episodes,
               bitmap_agg(episode) as unlock_episodes
        from dwm.dwm_csum_user_episode_unlock_success_1d
        where dt='${date_var}'
        group by 1,2,3,4,5,6,7,8
    ) as unlock_t1
    group by 1,2,3,4,5,6,7,8
),member as (
    select dt,user_id
    from dwm.dwm_trade_user_online_subscribe_1d
    where dt='${date_var}'
    group by 1,2
)
select user_id,
       md5(concat_ws('_',country_code,platform,app_version,app_language,is_member,short_play_code)) as md5_key,
       reg_days,
       country_code,
       platform,
       app_version,
       app_language,
       is_member,
       short_play_code,
       short_play_name,
       language_code,
       language_name,
       total_episodes,
       release_time,
       short_play_name_alias,
       short_play_type,
       class_id,
       class_name,
       sub_class_id,
       sub_class_name,
       content_type,
       series_genres,
       play_episodes,
       speed_up_episodes,
       pay_episodes,
       free_episodes,
       free_last_episode_cnt,
       pay_first_episode_cnt,
       eff_play_num,
       watch_times,
       play_time_real_episodes,
       avg_play_times,
       more_than30_episodes,
       more_than60_episodes,
       more_than90_episodes,
       more_than95_episodes,
       ad_unlock_episodes,
       unlock_episodes,
       now() as etl_tm
from(
    select t1.dt,cast(t1.user_id as bigint) as user_id,t1.reg_days,t1.country_code,cast(t1.platform as int) as platform,t1.app_version,t1.app_language,
           if(t3.user_id is not null,1,0) is_member,t1.short_play_code,
           -- dim_short_play_info
           t2.short_play_name,t2.language_code,t2.language_name,t2.total_episodes,t2.release_time,t2.short_play_name_alias,
           t2.short_play_type,t2.class_id,t2.class_name,t2.sub_class_id,t2.sub_class_name,t2.content_type,
           concat_ws('_',class_name,sub_class_name) as series_genres,
           t1.play_episodes,t1.speed_up_episodes,t1.pay_episodes,t1.free_episodes,t1.free_last_episode_cnt,t1.pay_first_episode_cnt,
           t1.eff_play_num,t1.watch_times,t1.play_time_real_episodes,t1.avg_play_times,t1.more_than30_episodes,t1.more_than60_episodes,
           t1.more_than90_episodes,t1.more_than95_episodes,t1.ad_unlock_episodes,t1.unlock_episodes
    from(
        select coalesce(rp.dt,ptr.dt,ppt.dt,ulk.dt) as dt,
               coalesce(rp.country_code,ptr.country_code,ppt.country_code,ulk.country_code) as country_code,
               coalesce(rp.platform,ptr.platform,ppt.platform,ulk.platform) as platform,
               coalesce(rp.app_version,ptr.app_version,ppt.app_version,ulk.app_version) as app_version,
               coalesce(rp.app_language,ptr.app_language,ppt.app_language,ulk.app_language) as app_language,
               coalesce(rp.user_id,ptr.user_id,ppt.user_id,ulk.user_id) as user_id,
               coalesce(rp.reg_days,ptr.reg_days,ppt.reg_days,ulk.reg_days) as reg_days,
               coalesce(rp.short_play_code,ptr.short_play_code,ppt.short_play_code,ulk.short_play_code) as short_play_code,
               bitmap_union(play_episodes) as play_episodes,
               bitmap_union(speed_up_episodes) as speed_up_episodes,
               bitmap_union(pay_episodes) as pay_episodes,
               bitmap_union(free_episodes) as free_episodes,
               sum(free_last_episode_cnt) as free_last_episode_cnt,
               sum(pay_first_episode_cnt) as pay_first_episode_cnt,
               -- play_time_real
               bitmap_union(eff_play_num) as eff_play_num,
               sum(watch_times) as watch_times,
               bitmap_union(play_time_real_episodes) as play_time_real_episodes,
               sum(watch_times)/bitmap_count(bitmap_union(play_time_real_episodes)) as avg_play_times,
               bitmap_union(more_than30_episodes) as more_than30_episodes,
               bitmap_union(more_than60_episodes) as more_than60_episodes,
               bitmap_union(more_than90_episodes) as more_than90_episodes,
               bitmap_union(more_than95_episodes) as more_than95_episodes,
               bitmap_union(ad_unlock_episodes) as ad_unlock_episodes,
               bitmap_union(unlock_episodes) as unlock_episodes
        from reel_play rp
        full join play_time_real ptr on
            rp.dt=ptr.dt and
            rp.country_code = ptr.country_code and
            rp.platform = ptr.platform and
            rp.app_version = ptr.app_version and
            rp.app_language = ptr.app_language and
            rp.user_id = ptr.user_id and
            rp.short_play_code = ptr.short_play_code
        full join playback_progress_track_1d ppt on
            rp.dt=ppt.dt and
            rp.country_code = ppt.country_code and
            rp.platform = ppt.platform and
            rp.app_version = ppt.app_version and
            rp.app_language = ppt.app_language and
            rp.user_id = ppt.user_id and
            rp.short_play_code = ppt.short_play_code
        full join unlock_t ulk on
            rp.dt=ulk.dt and
            rp.country_code = ulk.country_code and
            rp.platform = ulk.platform and
            rp.app_version = ulk.app_version and
            rp.app_language = ulk.app_language and
            rp.user_id = ulk.user_id and
            rp.short_play_code = ulk.short_play_code
        group by 1,2,3,4,5,6,7,8
    )t1
    left join dim.dim_short_play_id_info t2 on t1.short_play_code=t2.short_play_code
    left join member t3 on t1.dt=t3.dt and t1.user_id=t3.user_id
)t2;