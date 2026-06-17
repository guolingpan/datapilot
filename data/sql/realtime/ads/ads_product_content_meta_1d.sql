insert overwrite ads.ads_product_content_meta_1d partition(dt = '${date_var}')

with short_play as (
    select 
     a.short_play_code
    ,a.total_episodes
    ,a.origin_release_time
    ,a.short_play_name
    ,a.short_play_name_alias
    ,a.short_play_type
    ,a.short_play_business
    ,a.short_play_screenwriter
    ,a.short_play_chief_editor_of
    ,a.short_play_chief_editor_of_z
    ,a.short_play_content_team
    ,a.language_code
    ,a.language_name
    ,b.spend
    ,d.watch_unt
    ,c.unlock_unt
    ,d.finish_watch_15_unt
    ,e.like_unt
    ,array_join(array_distinct(array_concat(ifnull(b.country_code,[]),ifnull(c.country_code,[]),ifnull(d.country_code,[]),ifnull(e.country_code,[]))),',') country_code
    from  dim.dim_short_play_id_info  a
    left join (
        select short_play_code,sum(cost_amt)  spend,array_agg(distinct country_code)  country_code
        from   dwm.dwm_ad_advert_place_cost_1d
        where dt = '${date_var}'
        group by 1
    )  b on a.short_play_code = b.short_play_code
    left join (
        select short_play_code,bitmap_agg(user_id)  unlock_unt,array_agg(distinct country_code)  country_code
        from  (
            select short_play_code,user_id,country_code
            from  dwm.dwm_csum_user_episode_unlock_ad_success_1d
            where dt = '${date_var}'
            union all 
            select short_play_code,user_id,country_code
            from  dwm.dwm_csum_user_episode_unlock_success_1d
            where dt = '${date_var}'
        ) t
        group by 1

    ) c on a.short_play_code = c.short_play_code
    left join (
        select 
            t1.short_play_code
            ,t2.watch_unt
            ,bitmap_andnot(t2.end_episode_watch_unt,t3.end_episode_watch_15_unt)  finish_watch_15_unt  
            ,t1.country_code
        from (
            select  short_play_code ,array_agg(distinct country_code) country_code 
            from  dwm.dwm_watch_user_play_time_real_1d 
            where dt = '${date_var}'
            group by 1
        )  t1
        left join (
            select short_play_code
                  ,bitmap_union(watch_unt) watch_unt 
                  ,bitmap_union(end_episode_watch_unt)  end_episode_watch_unt
            from  dws.dws_watch_short_play_td
            where dt = '${date_var}'
            group by 1
        ) t2 on t1.short_play_code = t2.short_play_code
        left join 
        (   select short_play_code,bitmap_union(end_episode_watch_unt) end_episode_watch_15_unt
            from  dws.dws_watch_short_play_td
            where dt = date_sub('${date_var}',15)
            group by 1
        ) t3 on t2.short_play_code = t3.short_play_code

    ) d on a.short_play_code = d.short_play_code
    left join (
        select 
            get_json_object(event_extra,'$.reel_id')  short_play_code
            ,bitmap_agg(user_id)                      like_unt
            ,array_agg(distinct country_code)  country_code
        from  dwd.dwd_flow_app_event_all_view
        where dt = '${date_var}' and event_name = 'like_click'
        group by 1
    ) e on a.short_play_code = e.short_play_code
    where coalesce(b.short_play_code,c.short_play_code,d.short_play_code,e.short_play_code) is not null
)



select  '${date_var}'                                                                                        dt
    ,ifnull(a.short_play_code,'') short_play_code
    ,a.total_episodes
    ,a.origin_release_time
    ,a.short_play_name
    ,a.short_play_name_alias
    ,a.short_play_type
    ,a.short_play_business
    ,a.short_play_screenwriter
    ,a.short_play_chief_editor_of
    ,a.short_play_chief_editor_of_z
    ,a.short_play_content_team
    ,array_join(a.language_code,',')
    ,array_join(a.language_name,',')
    ,ifnull(a.spend,0)  + ifnull(b.spend,0)                                                                     spend
    ,bitmap_or(ifnull(a.watch_unt,bitmap_empty()),ifnull(b.watch_unt,bitmap_empty()))                           watch_unt
    ,bitmap_or(ifnull(a.unlock_unt,bitmap_empty()),ifnull(b.unlock_unt,bitmap_empty()))                         unlock_unt
    ,a.finish_watch_15_unt
    ,bitmap_or(ifnull(a.like_unt,bitmap_empty()),ifnull(b.like_unt,bitmap_empty()))                             like_unt
    ,a.country_code
    ,now()                                         etl_tm
from  short_play  a
left join 
(
    select 
        short_play_code
        ,spend
        ,watch_unt
        ,unlock_unt
        ,like_unt
    from ads.ads_product_content_meta_1d
    where dt <= date_sub('${date_var}',1) and dt >= '2025-04-19'
    qualify row_number() over(partition by short_play_code order by dt desc)  = 1
)  b on a.short_play_code = b.short_play_code
