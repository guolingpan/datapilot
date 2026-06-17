insert overwrite ads.ads_product_user_short_play_1d partition(dt='${date_var}')


with  play_time_real as (
    select 
         a.user_id
        ,a.short_play_code
        ,min(a.fst_tm)                                                fst_watch_tm
        ,min(a.lst_tm)                                                lst_watch_tm       
        ,ARRAY_AGG_DISTINCT(a.page_from)                              page_from
        ,sum(a.watch_times)                                           watch_tm
        ,bitmap_agg(a.episode)                                        episode_cnt        
        ,max(if(a.episode>=a.lock_begin+1,1,0))                       is_cross_lock
        ,max(if(a.episode>=b.total_episodes,1,0))                     is_finish_watch
        ,max(if(c.user_id is not null,1,0))                           is_like            
        ,sum(watch_cnt)                                               watch_cnt          
    from dwm.`dwm_watch_user_play_time_real_1d`    a 
    left join dim.dim_short_play_id_info           b   on a.short_play_code = b.short_play_code
    left join (
        select 
            distinct
            user_id,
            get_json_object(event_extra,'$.reel_id')  short_play_code
        from  dwd.dwd_flow_app_event_all_view
        where dt = '${date_var}' and event_name = 'like_click'
    ) c on a.user_id = c.user_id and a.short_play_code = c.short_play_code
    where dt = '${date_var}'
    group by 1,2
)


select 
    '${date_var}'                                               dt
    ,a.user_id
    ,a.short_play_code
    ,LEAST(a.fst_watch_tm   ,b.fst_watch_tm)                    fst_watch_tm
    ,greatest(a.lst_watch_tm,b.lst_watch_tm)                    lst_watch_tm
    ,array_distinct(array_concat(a.page_from,b.page_from))      page_from
    ,ifnull(a.watch_tm,0)  + ifnull(b.watch_tm,0)                watch_tm
    ,bitmap_or(ifnull(a.episode_cnt,bitmap_empty()),ifnull(b.episode_cnt,bitmap_empty()))      episode_cnt
    ,greatest( ifnull(a.is_cross_lock,0),ifnull(b.is_cross_lock,0))                             is_cross_lock
    ,greatest( ifnull(a.is_finish_watch,0),ifnull(b.is_finish_watch,0))                         is_finish_watch
    ,greatest( ifnull(a.is_like,0),ifnull(b.is_like,0))                                             is_like
    ,ifnull(a.watch_cnt,0) + ifnull(b.watch_cnt,0)                                             watch_cnt
    ,now()                          etl_tm
from  play_time_real  a
left join (
    select 
        user_id
        ,short_play_code
        ,fst_watch_tm
        ,lst_watch_tm
        ,page_from
        ,watch_tm
        ,episode_cnt
        ,is_cross_lock
        ,is_finish_watch
        ,is_like
        ,watch_cnt
    from  ads.ads_product_user_short_play_1d
    where dt <= date_sub('${date_var}',1) and dt >= '2025-04-19'
    qualify row_number() over(partition by user_id,short_play_code  order by  dt desc) = 1
) b on  a.user_id = b.user_id and a.short_play_code = b.short_play_code
