

insert overwrite ads.ads_api_user_watch_short_play_all partition(dt = '${date_var}')
select
    dt, 
    user_id,
    short_play_code,
    flag,
    abs(MURMUR_HASH3_32(concat_ws('-',user_id,short_play_code)))  id,
    dt                                                            watch_tm,
    now()                                                         etl_tm
from  (
    select
        dt, 
        ifnull(user_id,0) user_id,
        ifnull(short_play_code,0) short_play_code,
        max(if(eff_watch_cnt > 0,1,0))  flag   
    from  dwm.dwm_watch_user_play_time_real_1d
    where dt = '${date_var}'
    group by 1,2,3
) t 
