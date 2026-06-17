-- 每日脚本
insert overwrite dws.dws_watch_short_play_td partition (dt='${date_var}')
select dt,app_language,short_play_code,
       bitmap_union(watch_unt) as                    watch_unt,
       bitmap_union(eff_watch_unt) as                eff_watch_unt,
       bitmap_union(fst_episode_watch_unt) as        fst_episode_watch_unt,
       bitmap_union(fst_eff_episode_watch_unt) as    fst_eff_episode_watch_unt,
       bitmap_union(episode_2_watch_unt) as          episode_2_watch_unt,
       bitmap_union(episode_10_watch_unt) as         episode_10_watch_unt,
       bitmap_union(episode_20_watch_unt) as         episode_20_watch_unt,
       bitmap_union(episode_30_watch_unt) as         episode_30_watch_unt,
       bitmap_union(episode_40_watch_unt) as         episode_40_watch_unt,
       bitmap_union(episode_50_watch_unt) as         episode_50_watch_unt,
       bitmap_union(episode_60_watch_unt) as         episode_60_watch_unt,
       bitmap_union(episode_70_watch_unt) as         episode_70_watch_unt,
       bitmap_union(episode_80_watch_unt) as         episode_80_watch_unt,
       bitmap_union(episode_90_watch_unt) as         episode_90_watch_unt,
       bitmap_union(episode_more100_watch_unt) as    episode_more100_watch_unt,
       bitmap_union(end_episode_watch_unt) as        end_episode_watch_unt,
       bitmap_union(end_eff_episode_watch_unt) as    end_eff_episode_watch_unt,
       sum(watch_cnt) as watch_cnt,
       sum(watch_times) as watch_times,
       sum(eff_watch_times) as eff_watch_times,
       now() as etl_tm
from(
    select '${date_var}' as dt,app_language,short_play_code,
           watch_unt,eff_watch_unt,fst_episode_watch_unt,fst_eff_episode_watch_unt,episode_2_watch_unt,episode_10_watch_unt,
           episode_20_watch_unt,episode_30_watch_unt,episode_40_watch_unt,episode_50_watch_unt,episode_60_watch_unt,
           episode_70_watch_unt,episode_80_watch_unt,episode_90_watch_unt,episode_more100_watch_unt,end_episode_watch_unt,
           end_eff_episode_watch_unt,watch_cnt,watch_times,eff_watch_times
    from dws.dws_watch_short_play_td
    where dt=date_sub('${date_var}',interval 1 day )
    union all
    select '${date_var}' as dt,a.app_language,a.short_play_code,
           bitmap_union(to_bitmap(a.user_id)) as watch_unt,
           bitmap_union(if(a.eff_watch_cnt>0,to_bitmap(a.user_id),null)) as eff_watch_unt,
           bitmap_union(if(a.episode=1,to_bitmap(a.user_id),null)) as fst_episode_watch_unt,
           bitmap_union(if(a.eff_watch_cnt>0 and a.episode=1,to_bitmap(a.user_id),null)) as fst_eff_episode_watch_unt,
           bitmap_union(if(a.episode=2,to_bitmap(a.user_id),null)) as episode_2_watch_unt,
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
           sum(watch_times) as watch_times,
           sum(eff_watch_times) as eff_watch_times
    from dwm.dwm_watch_user_play_time_real_1d a
    left join dim.dim_short_play_id_info b on a.short_play_code=b.short_play_code
    where a.dt='${date_var}'
    group by 1,2,3
)t1
group by 1,2,3;

-- 初始化脚本
/**
insert overwrite dws.dws_watch_short_play_td partition (dt='${date_var}')
select '${date_var}' as dt,a.app_language,a.short_play_code,
       bitmap_union(to_bitmap(a.user_id)) as watch_unt,
       bitmap_union(if(a.eff_watch_cnt>0,to_bitmap(a.user_id),null)) as eff_watch_unt,
       bitmap_union(if(a.episode=1,to_bitmap(a.user_id),null)) as fst_episode_watch_unt,
       bitmap_union(if(a.eff_watch_cnt>0 and a.episode=1,to_bitmap(a.user_id),null)) as fst_eff_episode_watch_unt,
       bitmap_union(if(a.episode=2,to_bitmap(a.user_id),null)) as episode_2_watch_unt,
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
       sum(watch_times) as watch_times,
       sum(eff_watch_times) as eff_watch_times,
       now() as etl_time
from dwm.dwm_watch_user_play_time_real_1d a
left join dim.dim_short_play_id_info b on a.short_play_code=b.short_play_code
where dt<='${date_var}'
group by 1,2,3;

*/