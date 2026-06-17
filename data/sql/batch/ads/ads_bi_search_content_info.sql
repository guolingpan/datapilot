-- 搜索内容,次数
insert overwrite table ads.ads_bi_search_content_info partition (dt='${date_var}')
select coalesce(platform,'') as platform,coalesce(app_version,'') as app_version,coalesce(content,'') as content,
       sum(show_cnt) as search_cnt,current_timestamp as etl_tm
from dwm.dwm_flow_user_search_page_1d
where dt='${date_var}' and event_name in ('search_content')
group by 1,2,3;