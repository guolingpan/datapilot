/**
create table dwm.dwm_flow_user_reel_show_1d(
    user_id bigint comment "用户id",
    platform varchar(65533) comment "手机系统（1：android 2：ios)",
    os_version varchar(65533) comment "手机具体的系统版本例如 ios17,ios18等",
    sys_language varchar(65533) comment "系统语言",
    app_language varchar(65533) comment "界面语言",
    country_code varchar(65533) comment "国家代码",
    app_version varchar(65533) comment "app版本号",
    short_play_code bigint comment "剧code",
    scene varchar(65533) comment "播放场景",
    module_id bigint comment "模块id",
    module_name varchar(65533) comment "模块名",
    type varchar(65533) comment "类型 正片：positive 预告片：trailer",
    ab_test_id varchar(65533) comment "AB实验ID（cms）",
    level_type varchar(65533) comment "实验名",
    level_num varchar(65533) comment "实验分组",
    position_id varchar(65533) comment "模块中剧位置id",
    resource_bit_id varchar(65533) comment "上报后台资源位的id（自增序列id）",
    audiences_recommend_id varchar(65533) comment "受众规则id",
    tab_id bigint comment "tab栏id",
    tab_name varchar(65533) comment "tab栏名称",
    reg_tm string comment "注册日期（年月日-时分秒)",
    reg_days bigint comment "(事件时间-注册的日期）可以用来判断是否是新老用户",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "注册国家",
    reg_platform int comment "注册平台 1：android  2：iOS",
    fst_unlock_sp_id int comment "首次解锁剧id",
    show_cnt bigint comment "曝光次数",
    fst_tm string comment "当天首次曝光时间",
    lst_tm string comment "当天末次曝光时间",
    etl_tm string comment "清洗时间"
) comment 'reel_show剧曝光轻度汇总表,(t-1)的数据'
partitioned by (dt string comment '日期')
row format delimited fields terminated by '\001' lines terminated by '\n'
stored as parquet;

 */
 
 
 
 
 
 
  
 
insert overwrite table dwm.dwm_flow_user_reel_show_1d partition(dt='${date_var}')
with reel_show as (-- 要先去重
    select dt,user_id,event_id,server_time,platform,os_version,sys_language,app_language,country_code,app_version,
           u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
           short_play_code,scene,module_id,module_name,type,ab_test_id,level_type,level as level_num,position_id,resource_bit_id,
           audiences_recommend_id,
           tab_id,tab_name
    from(
        select a.dt,
               a.user_id,
               a.event_id,
               a.server_time,
               a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
               a.u_create_time,a.u_device_id,a.u_country_code,a.u_platform,a.u_short_play_id,
			   short_play_code,scene,
		       module_id,module_name,type,ab_test_id,level_type,level,position_id,resource_bit_id,audiences_recommend_id,tab_id,tab_name,
		
               row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,a.sort_field ) rn
        from dwd.dwd_flow_app_event_all_user  a
		LATERAL VIEW  json_tuple(event_extra, 'reel_id', 'scene','module_id','module_name','type','ab_test_id','level_type','level','position_id','resource_bit_id','audiences_recommend_id','tab_id','tab_name')
				AS short_play_code, scene,module_id,module_name,type,ab_test_id,level_type,level,position_id,resource_bit_id,audiences_recommend_id,tab_id,tab_name
		
        where a.dt='${date_var}' and a.event_name in ('reel_show') and a.u_device_id is not null
    )t1
    where rn=1
)
select a.user_id,
       a.platform,
       a.os_version,
       a.sys_language,
       a.app_language,
       a.country_code,
       a.app_version,
       cast(a.short_play_code as bigint) as short_play_code,
       a.scene,
       cast(a.module_id as bigint) as module_id,
       a.module_name,
       a.type,
       a.ab_test_id,
       a.level_type,
       a.level_num,
       a.position_id,
       a.resource_bit_id,
       a.audiences_recommend_id,
       cast(a.tab_id as bigint) as tab_id,
       tab_name,
       a.u_create_time as reg_tm,
       datediff(a.dt,date(a.u_create_time)) as reg_days,
	   a.u_device_id as reg_device_id,
       a.u_country_code as reg_country_code,
       a.u_platform as reg_platform,
       a.u_short_play_id as fst_unlock_sp_id,
       count(1) as  show_cnt,-- 曝光次数
       min(server_time) as fst_tm , --  当天首次曝光时间
       max(server_time) as lst_tm,   -- 当天末次曝光时间
	   current_timestamp() as etl_tm
from reel_show a
group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26;
 
 
 
 
 
 
 
 
 
 
 
 /*
 
insert overwrite table dwm.dwm_flow_user_reel_show_1d partition(dt='${date_var}')
with reel_show as (-- 要先去重
    select dt,user_id,event_id,server_time,platform,os_version,sys_language,app_language,country_code,app_version,
           u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
           short_play_code,scene,module_id,module_name,type,ab_test_id,level_type,level_num,position_id,resource_bit_id,
           audiences_recommend_id,
           tab_id,tab_name
    from(
        select a.dt,
               a.user_id,
               a.event_id,
               a.server_time,
               a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
               a.u_create_time,a.u_device_id,a.u_country_code,a.u_platform,a.u_short_play_id,
               get_json_object(event_extra,'$.reel_id') as short_play_code,
               get_json_object(event_extra,'$.scene') as scene,
               get_json_object(event_extra,'$.module_id') as module_id,
               get_json_object(event_extra,'$.module_name') as module_name,
               get_json_object(event_extra,'$.type') as type,
               get_json_object(event_extra,'$.ab_test_id') as ab_test_id,
               get_json_object(event_extra,'$.level_type') as level_type,
               get_json_object(event_extra,'$.level') as level_num,
               get_json_object(event_extra,'$.position_id') as position_id,
               get_json_object(event_extra,'$.resource_bit_id') as resource_bit_id,
               get_json_object(event_extra,'$.audiences_recommend_id') as audiences_recommend_id,
               get_json_object(event_extra,'$.tab_id') as tab_id,
               get_json_object(event_extra,'$.tab_name') as tab_name,
               row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,a.sort_field ) rn
        from dwd.dwd_flow_app_event_all_user  a
        where a.dt='${date_var}' and a.event_name in ('reel_show')
    )t1
    where rn=1
)
select a.user_id,
       a.platform,
       a.os_version,
       a.sys_language,
       a.app_language,
       a.country_code,
       a.app_version,
       cast(a.short_play_code as bigint) as short_play_code,
       a.scene,
       cast(a.module_id as bigint) as module_id,
       a.module_name,
       a.type,
       a.ab_test_id,
       a.level_type,
       a.level_num,
       a.position_id,
       a.resource_bit_id,
       a.audiences_recommend_id,
       cast(a.tab_id as bigint) as tab_id,
       tab_name,
       a.u_create_time as reg_tm,
       datediff(a.dt,date(a.u_create_time)) as reg_days,
	   a.u_device_id as reg_device_id,
       a.u_country_code as reg_country_code,
       a.u_platform as reg_platform,
       a.u_short_play_id as fst_unlock_sp_id,
       count(1) as  show_cnt,-- 曝光次数
       min(server_time) as fst_tm , --  当天首次曝光时间
       max(server_time) as lst_tm,   -- 当天末次曝光时间
	   current_timestamp() as etl_tm
from reel_show a
group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26;


*/