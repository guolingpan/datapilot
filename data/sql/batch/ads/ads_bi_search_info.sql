insert overwrite table ads.ads_bi_search_info partition (dt='${date_var}')
select coalesce(a.platform,b.platform) as platform,
       coalesce(a.app_version,b.app_version) as app_version,
       a.dau,
       b.search_click_unt,
       b.search_page_click_unt,
       b.search_all_click_unt,
       b.search_all_show_unt,
       b.search_result_click_cnt,
       b.search_result_show_cnt,
       b.search_page_click_cnt,
       current_timestamp() as etl_tm
from(
    select dt,coalesce(platform,'') as platform,coalesce(app_version,'') as app_version,bitmap_agg(user_id) as dau
    from dwm.dwm_user_wide_active_1d
    where dt='${date_var}' and event_name in('app_start','app_launch','interactive')
    group by 1,2,3
)a
full join(
    select dt,coalesce(platform,'') as platform,coalesce(app_version,'') as app_version,
           bitmap_agg(if(event_name='search_click',user_id,null)) as search_click_unt,
           bitmap_agg(if(event_name='search_page_click',user_id,null)) as search_page_click_unt,
           bitmap_agg(if(event_name='search_all_click',user_id,null)) as search_all_click_unt,
           bitmap_agg(if(event_name='search_all_show',user_id,null)) as search_all_show_unt,
           sum(if(event_name='search_result_click',show_cnt,null)) as search_result_click_cnt,
           sum(if(event_name='search_result_show',show_cnt,null)) as search_result_show_cnt,
           sum(if(event_name='search_page_click',show_cnt,null)) as search_page_click_cnt
    from(
        select dt,event_name,platform,app_version,user_id,show_cnt
        from dwm.dwm_flow_user_search_page_1d
        where dt='${date_var}' and event_name in ('search_click','search_page_click','search_all_click','search_all_show')
        union all
        select dt,event_name,platform,app_version,user_id,show_cnt
        from dwm.dwm_flow_user_search_result_1d
        where dt='${date_var}'
    )t1
    group by 1,2,3
) b on a.dt=b.dt and a.platform=b.platform and a.app_version=b.app_version;


