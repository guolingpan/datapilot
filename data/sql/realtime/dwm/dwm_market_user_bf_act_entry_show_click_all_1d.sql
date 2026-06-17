insert overwrite  dwm.`dwm_market_user_bf_act_entry_show_click_all_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
with order_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                get_json_object(a.event_extra,'$.scene')          as  `scene`,
                get_json_object(a.event_extra,'$.resource_bit_id')              as  resource_bit_id,
                get_json_object(a.event_extra,'$.module_id')            as  module_id,
                get_json_object(a.event_extra,'$.position_id')          as  position_id,
                get_json_object(a.event_extra,'$.skip_type')          as  `skip_type`,
                get_json_object(a.event_extra,'$.activity_name')              as  activity_name,
                get_json_object(a.event_extra,'$.activity_id')            as  activity_id,
                get_json_object(a.event_extra,'$.h5_address')              as  h5_address,
                get_json_object(a.event_extra,'$.audience_id')            as  audience_id,
                cast(get_json_object(a.event_extra,'$.reel_id') as int)            as  short_play_code
      from (

        select a.dt,
            a.platform,
            a.event_name,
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
      and a.event_name in  ('bf_act_entry_show_all','bf_act_entry_click_all')
      qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) = 1
      ) a
)




select
a.dt,
a.user_id,
 md5(concat_ws('-',
   a.user_id,a.event_name,a.platform,a.os_version,a.sys_language,a.country_code,a.app_language,a.app_version,
   a.`scene`,
   a.resource_bit_id,
   a.module_id,
   a.position_id,
   a.skip_type,
   a.activity_name,
   a.activity_id,
   a.h5_address,
   a.audience_id,
   a.short_play_code
)) as md5_key,
a.event_name,
a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version,
a.`scene`,
a.resource_bit_id,
a.module_id,
a.position_id,
a.skip_type,
a.activity_name,
a.activity_id,
a.h5_address,
a.audience_id
,a.short_play_code
,b.create_time reg_tm
,datediff(a.dt,b.create_time) as reg_days
,b.device_id as reg_device_id
,b.country_code as reg_country_code
,b.platform as reg_platform
,b.short_play_id as fst_unlock_sp_id
,count(1) as   show_click_cnt
,min(server_time) as fst_tm  --  当天首次推送时间
,max(server_time) as lst_tm   -- 当天末次推送时间
,now() as etl_tm
from order_info a
inner join dim.dim_user_account_view b on a.user_id=b.user_id
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26
 ;
