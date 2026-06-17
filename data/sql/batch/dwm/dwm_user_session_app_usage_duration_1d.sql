/**
create table dwm.dwm_user_session_app_usage_duration_1d(
    user_id bigint comment "用户id",
    platform int comment "手机系统（androidios)",
    os_version varchar(65533) comment "手机具体的系统版本例如 ios17,ios18等",
    sys_language varchar(65533) comment "系统语言",
    app_language varchar(65533) comment "界面语言",
    country_code varchar(65533) comment "国家代码",
    app_version varchar(65533) comment "app版本号",
    duration int comment "时长",
    session_id varchar(65533) comment "唯一标识符",
    start_time string comment "开始时间",
    end_time string comment "结束时间",
    reg_tm string comment "注册日期（年月日-时分秒)",
    reg_days bigint comment "(事件时间-注册的日期）可以用来判断是否是新老用户",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "国家编码",
    reg_platform int comment "平台 1-安卓 2-ios",
    fst_unlock_sp_id bigint comment "首次解锁剧id",
    show_cnt bigint comment "会话次数",
    fst_tm string comment "推送首次展示时间",
    lst_tm string comment "推送末次展示时间",
    etl_tm string comment ""
) comment '会话事件表'
partitioned by (dt string comment '日期')
row format delimited fields terminated by '\001' lines terminated by '\n'
stored as parquet;

 */

insert overwrite dwm.dwm_user_session_app_usage_duration_1d partition(dt='${date_var}')
with base as (
    select a.dt,a.user_id,a.event_id,a.event_name,a.server_time,a.platform,a.os_version,a.sys_language,a.app_language,
           a.country_code,a.app_version,
		    u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
           get_json_object(a.event_extra,'$.duration')          as  duration,
           get_json_object(a.event_extra,'$.session_id')        as  session_id,
           get_json_object(a.event_extra,'$.start_time')        as  start_time,
           get_json_object(a.event_extra,'$.end_time')          as  end_time
    from (
        select a.dt,a.platform,a.event_name,a.user_id,a.event_id,a.os_version,a.sys_language,a.country_code,a.app_language,
             a.app_version,a.event_extra,a.server_time,--  数据上报时间
			  u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
             row_number() over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field) rn
        from dwd.dwd_flow_app_event_all_user  a
        where a.dt='${date_var}' and a.event_name = 'app_usage_duration' and a.u_device_id is not null
    ) a
    where rn=1
)
select a.user_id,a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version,cast(a.duration as int) as duration,
       a.session_id,from_unixtime(cast((a.start_time/ 1000) as bigint)) as start_time,from_unixtime(cast((a.end_time/ 1000) as bigint)) as end_time,
       
	       a.u_create_time as reg_tm,
           datediff(a.dt,a.u_create_time) as reg_days,
           a.u_device_id as reg_device_id,
           a.u_country_code as reg_country_code,
           a.u_platform as reg_platform,
           a.u_short_play_id as fst_unlock_sp_id,
       count(1)  show_cnt,
       min(server_time) as fst_tm,
       max(server_time) as lst_tm,
       current_timestamp() as etl_tm
from base a

group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17;
