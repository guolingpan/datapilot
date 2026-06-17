insert overwrite table test.test_app_event_all_server_time partition(dt)
--select 'aaa1','reel_play',from_unixtime(unix_timestamp('${date_var}', 'yyyy-MM-dd'), 'yyyy-MM-dd'),now(),'${date_var}';
select sys_language,app_language,dt,current_timestamp(),dt
from dwm.dwm_watch_user_play_time_real_1d where dt = date_add('${date_var}', -2) and watch_times > 10000 and short_play_code = 718375
union all
select sys_language,app_language,dt,current_timestamp(),dt
from dwm.dwm_watch_user_play_time_real_1d where dt = date_add('${date_var}', -1) and watch_times > 10000 and short_play_code = 701520
union all
select sys_language,app_language,dt,current_timestamp(),dt
from dwm.dwm_watch_user_play_time_real_1d where dt = '${date_var}' and watch_times > 10000 and short_play_code = 702219