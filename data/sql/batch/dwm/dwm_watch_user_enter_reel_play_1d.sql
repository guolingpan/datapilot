/**
create table dwm.dwm_watch_user_enter_reel_play_1d(
    user_id bigint comment "用户id",
    platform varchar(65533) comment "手机系统",
    os_version varchar(65533) comment "手机具体的系统版本例如 ios17,ios18等",
    sys_language varchar(65533) comment "系统语言",
    app_language varchar(65533) comment "界面语言",
    country_code varchar(65533) comment "国家代码",
    app_version varchar(65533) comment "app版本号",
    page_from varchar(65533) comment "前向来源",
    short_play_code bigint comment "短剧code",
    first_drama varchar(65533) comment "是否首个播放剧",
    module_id varchar(65533) comment "首页各模块名称",
    module_name varchar(65533) comment "首页各模块的位置id",
    module_type varchar(65533) comment "模块类型",
    reg_tm string comment "注册日期（年月日-时分秒)",
    reg_days bigint comment "(事件时间-注册的日期）可以用来判断是否是新老用户",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "国家编码",
    reg_platform int comment "平台 1-安卓 2-ios",
    fst_unlock_sp_id bigint comment "首次解锁剧id",
    enter_cnt bigint comment "进入播放次数",
    fst_tm string comment "当天首次进入时间",
    lst_tm string comment "当天末次进入时间",
    etl_tm string comment "清洗时间"
) comment 'enter_reel_play进入播放页_轻度汇总表'
partitioned by(dt date comment "日期(事件时间）")
row format delimited fields terminated by '\001' lines terminated by '\n'
stored as parquet;

 */

insert overwrite dwm.dwm_watch_user_enter_reel_play_1d partition (dt='${date_var}')
with a as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version,u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,
			      u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
               row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field) rn
        from dwd.dwd_flow_app_event_all_user
        where dt='${date_var}'and event_name in('enter_reel_play')
            and user_id is not null and u_device_id is not null
    ) a1
    where rn=1
)
select user_id,
       platform,
       os_version,
       sys_language,
       app_language,
       country_code,
       app_version,
       page_from,
       cast(short_play_code as bigint) as short_play_code,
       first_drama,
       module_id,
       module_name,
       module_type,
       reg_tm,
       reg_days,
       reg_device_id,
       reg_country_code,
       reg_platform,
       fst_unlock_sp_id,
       enter_cnt,
       fst_tm,
       lst_tm,
       current_timestamp() as etl_tm
from(
    select a.dt,a.user_id,a.platform,a.os_version,a.sys_language,a.app_language,
           a.country_code,a.app_version,
           get_json_object(a.event_extra,'$.from') as page_from,
           get_json_object(a.event_extra,'$.reel_id') as short_play_code,
           get_json_object(a.event_extra,'$.first_drama') as first_drama,
           get_json_object(a.event_extra,'$.module_id') as module_id,
           get_json_object(a.event_extra,'$.module_name') as module_name,
           get_json_object(a.event_extra,'$.module_type') as module_type,
           a.u_create_time as reg_tm,
           datediff(a.dt,a.u_create_time) as reg_days,
           a.u_device_id as reg_device_id,
           a.u_country_code as reg_country_code,
           a.u_platform as reg_platform,
           a.u_short_play_id as fst_unlock_sp_id,
           count(1) as  enter_cnt,-- 展示次数
           min(server_time) as fst_tm , --  当天首次展示时间
           max(server_time) as lst_tm   -- 当天末次展示时间
    from a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20
)t1;