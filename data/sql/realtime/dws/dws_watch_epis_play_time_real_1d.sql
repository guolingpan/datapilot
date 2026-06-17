insert overwrite dws.dws_watch_epis_play_time_real_1d partition(dt='${date_var}')
select dt,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,short_play_code,episode,
                     scene,reg_country_code,reg_platform)) as md5_key,
       platform,
       os_version,
       sys_language,
       app_language,
       country_code,
       app_version,
       short_play_code,
       episode,
       scene,
       reg_country_code,
       reg_platform,
       sum(watch_cnt) as watch_cnt,
       sum(watch_times) as watch_times,
       sum(eff_watch_cnt) as eff_watch_cnt,
       sum(eff_watch_times) as eff_watch_times,
       bitmap_union(to_bitmap(user_id)) as watch_unt,
       bitmap_union(if(eff_watch_cnt>0,to_bitmap(user_id),null)) as eff_watch_unt,
       min(fst_tm) as fst_tm,
       max(lst_tm) as lst_tm,
       now() as etl_tm
from dwm.dwm_watch_user_play_time_real_1d
where dt='${date_var}'
group by 1,2,3,4,5,6,7,8,9,10,11,12,13;