 


-- module_type    埋点文档里没有
-- short_play_id  埋点文档里没有 
-- module_id    模块id
-- 
-- 
-- position_id  模块中剧位置id 

SET enable_spill = true;

SET spill_mode =    "force" ;

-- ------------------------------
set query_timeout = 900;

   insert overwrite dwm.`dwm_watch_user_playback_progress_track_1d_mid_mod2`  partition(dt='${date_var}',user_id_mod=2)  -- 表达式分区建表才支持 这种写法--- 
with playback_progress_track as (-- 要先去重
   select a.dt, 
       a.platform,
       a.user_id,
       a.event_id,
	   a.os_version,
       a.sys_language,
       a.country_code,
	   a.app_language,
	   a.app_version, 
       a.event_extra,
       a.server_time --  数据上报时间 
 from dwd.dwd_flow_app_event_all_view  a 
where a.dt='${date_var}'
and a.event_name in ('playback_progress_track')  
and   pmod(user_id,3)=2

qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc) =1
 
)

select     a.dt,
          pmod(user_id,3) as user_id_mod,
           a.user_id,
		   a.event_id,
		   a.server_time,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           cast(parse_json(event_extra) -> 'reel_id' as int ) as short_play_code,
           cast(parse_json(event_extra) -> 'episode' as int) as episode,
           cast(parse_json(event_extra) -> 'scene' as string) as scene,
           cast(parse_json(event_extra) -> 'is_free' as int) as is_free,
		   cast(parse_json(event_extra) -> 'from' as string) as page_from,
           cast(parse_json(event_extra) -> 'type' as string) as type,
		   cast(parse_json(event_extra) -> 'ab_test_id'  as string) as ab_test_id,
           cast(parse_json(event_extra) -> 'level_type'  as string) as level_type,
		   cast(parse_json(event_extra) -> 'level'  as string) as level_num,
           cast(parse_json(event_extra) -> 'logic'  as string) as logic,		   
		   cast(parse_json(event_extra) -> 'unlock_type'  as string) as unlock_type,
           cast(parse_json(event_extra) -> 'lock_begin' as string) as lock_begin,
		   cast(parse_json(event_extra) -> 'watch_progress_percent' as string) as watch_progress_percent,
		   cast(parse_json(event_extra) -> 'speed_level'  as string) as  speed_level
    from playback_progress_track a   
 where cast(parse_json(event_extra) -> 'reel_id' as int ) >0 and cast(parse_json(event_extra) -> 'watch_progress_percent' as string) <101 -- 过滤掉没有剧code的数据-------------
  ;




