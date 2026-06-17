insert into ads.ads_bi_short_play_retention_td
with complete as(
    select newe.dt,newe.short_play_code,
           bitmap_union(to_bitmap(user_id)) as complete_unt
    from dws.dws_watch_user_short_play_new_episode_td newe
    inner join dim.dim_short_play_id_info sp on newe.short_play_code=sp.short_play_code
    where dt='${date_var}' and newe.max_episode>=total_episodes
    group by 1,2
),result as (
    select b.dt,b.short_play_code,
           bitmap_count(b.watch_unt) as watch_unt,
           bitmap_count(complete.complete_unt) as complete_unt,
           round(bitmap_count(complete.complete_unt)/bitmap_count(b.watch_unt),4) as complete_rate,
           bitmap_count(b.fst_eff_episode_watch_unt) as fst_eff_episode_watch_unt,
           round(bitmap_count(b.fst_eff_episode_watch_unt)/bitmap_count(b.watch_unt),4) as fst_eff_episode_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_2_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_2_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_10_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_10_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_20_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_20_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_30_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_30_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_40_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_40_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_50_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_50_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_60_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_60_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_70_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_70_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_80_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_80_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_90_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_90_watch_rate,
           round(bitmap_count(bitmap_and(b.episode_more100_watch_unt,fst_episode_watch_unt))/bitmap_count(b.fst_episode_watch_unt),4) as episode_more100_watch_rate
    from(
        select dt,short_play_code,
               bitmap_union(watch_unt) as watch_unt,
               bitmap_union(fst_episode_watch_unt) as fst_episode_watch_unt,
               bitmap_union(fst_eff_episode_watch_unt) as fst_eff_episode_watch_unt,
               bitmap_union(episode_2_watch_unt) as episode_2_watch_unt,
               bitmap_union(episode_10_watch_unt) as episode_10_watch_unt,
               bitmap_union(episode_20_watch_unt) as episode_20_watch_unt,
               bitmap_union(episode_30_watch_unt) as episode_30_watch_unt,
               bitmap_union(episode_40_watch_unt) as episode_40_watch_unt,
               bitmap_union(episode_50_watch_unt) as episode_50_watch_unt,
               bitmap_union(episode_60_watch_unt) as episode_60_watch_unt,
               bitmap_union(episode_70_watch_unt) as episode_70_watch_unt,
               bitmap_union(episode_80_watch_unt) as episode_80_watch_unt,
               bitmap_union(episode_90_watch_unt) as episode_90_watch_unt,
               bitmap_union(episode_more100_watch_unt) as episode_more100_watch_unt
        from dws.dws_watch_short_play_td
        where dt='${date_var}'
        group by 1,2
    )b
    left join complete on b.dt=complete.dt and b.short_play_code=complete.short_play_code
)
select '${date_var}' as dt,t1.short_play_code,t1.short_play_name,t1.language_name,t1.short_play_type,t1.total_episodes,t1.pub_time,
       watch_unt,
       complete_unt,
       complete_rate,
       fst_eff_episode_watch_unt,
       fst_eff_episode_watch_rate,
       episode_2_watch_rate,
       episode_10_watch_rate,
       episode_20_watch_rate,
       episode_30_watch_rate,
       episode_40_watch_rate,
       episode_50_watch_rate,
       episode_60_watch_rate,
       episode_70_watch_rate,
       episode_80_watch_rate,
       episode_90_watch_rate,
       episode_more100_watch_rate,
       now() as etl_tm
from dim.dim_short_play_id_info t1
left join result on t1.short_play_code=result.short_play_code;