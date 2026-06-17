insert overwrite test.test_flow_user_reel_show_1d_mid_mod2 partition(dt='2025-08-19')
with reel_show as (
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
       a.server_time
 from dwd.dwd_flow_app_event_all_view a
where a.dt='2025-08-19'
and a.event_name in ('reel_show')
and   pmod(user_id,6)=2
)
select     a.dt, pmod(user_id,6) as user_id_mod,
           a.user_id,
           a.event_id,
           a.server_time,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           cast(parse_json(event_extra) -> 'reel_id' as bigint) as  short_play_code,
           /*1 as  short_play_code,*/
           "" as scene,
           1 as module_id,
           ""  as module_name,
           "" as type,
           "" as ab_test_id,
           "" as level_type,
           "" as level_num,
           "" as position_id,
           "" as resource_bit_id,
           "" as audiences_recommend_id,
           1 as tab_id,
           "" as tab_name,
           /*cast(parse_json(event_extra) -> 'reel_id' as bigint) as  short_play_code,
           cast(parse_json(event_extra) -> 'scene' as string) as scene,
           cast(parse_json(event_extra) -> 'module_id' as bigint)as module_id,
           cast(parse_json(event_extra) -> 'module_name' as string)  as module_name,
           cast(parse_json(event_extra) -> 'type' as string) as type,
           cast(parse_json(event_extra) -> 'ab_test_id' as string) as ab_test_id,
           cast(parse_json(event_extra) -> 'level_type' as string) as level_type,
           cast(parse_json(event_extra) -> 'level_num' as string) as level_num,
           cast(parse_json(event_extra) -> 'position_id' as string) as position_id,
           cast(parse_json(event_extra) -> 'resource_bit_id' as string) as resource_bit_id,
           cast(parse_json(event_extra) -> 'audiences_recommend_id' as string) as audiences_recommend_id,
           cast(parse_json(event_extra) -> 'tab_id' as bigint) as tab_id,
           cast(parse_json(event_extra) -> 'tab_name' as string) as tab_name,*/
           now() as etl_tm
from reel_show a
;