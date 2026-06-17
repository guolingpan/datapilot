/**
create table dwm.dwm_flow_user_search_page_1d(
    user_id bigint comment "用户id",
    event_name varchar(65533) comment "事件名",
    platform varchar(65533) comment "手机系统",
    os_version varchar(65533) comment "手机具体的系统版本例如 ios17,ios18等",
    sys_language varchar(65533) comment "系统语言",
    app_language varchar(65533) comment "界面语言",
    country_code varchar(65533) comment "国家代码",
    app_version varchar(65533) comment "app版本号",
    content varchar(65533) comment "内容",
    search_type varchar(65533) comment "类型",
    reg_tm string comment "注册日期（年月日-时分秒)",
    reg_days bigint comment "(事件时间-注册的日期）可以用来判断是否是新老用户",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "国家编码",
    reg_platform int comment "平台 1-安卓 2-ios",
    fst_unlock_sp_id bigint comment "首次解锁剧id",
    show_cnt bigint comment "展示次数",
    fst_tm string comment "当天首次展示时间",
    lst_tm string comment "当天末次展示时间",
    etl_tm string comment "清洗时间"
) comment 'search_page展示,点击相关多个事件_轻度汇总表'
partitioned by(dt date comment "日期(事件时间）")
row format delimited fields terminated by '\001' lines terminated by '\n'
stored as parquet;

 */

insert overwrite dwm.dwm_flow_user_search_page_1d partition (dt='${date_var}')
with a as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,

               row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field) rn
        from dwd.dwd_flow_app_event_all_user
        where dt='${date_var}'and event_name in('search_click','search_page_show','search_history_show','search_all_show',
            'search_page_click','search_history_click','search_all_click','search_content')
            and user_id is not null and u_device_id is not null
    ) a1
    where rn=1
)
select user_id,
       event_name,
       platform,
       os_version,
       sys_language,
       app_language,
       country_code,
       app_version,
       content,
       search_type,
       cast(short_play_code as bigint) as short_play_code,
       reg_tm,
       reg_days,
       reg_device_id,
       reg_country_code,
       reg_platform,
       fst_unlock_sp_id,
       recharge_show_cnt,
       fst_tm,
       lst_tm,
       current_timestamp() as etl_tm
from(
    select a.dt,a.user_id,a.event_name,a.platform,a.os_version,a.sys_language,a.app_language,
           a.country_code,a.app_version,
           get_json_object(a.event_extra,'$.content') as content,
           get_json_object(a.event_extra,'$.type') as search_type,
           get_json_object(a.event_extra,'$.reel_id') as short_play_code,
           b.create_time as reg_tm,
           datediff(a.dt,b.create_time) as reg_days,
           b.device_id as reg_device_id,
           b.country_code as reg_country_code,
           b.platform as reg_platform,
           b.short_play_id as fst_unlock_sp_id,
           count(1) as  recharge_show_cnt,-- 展示次数
           min(server_time) as fst_tm , --  当天首次展示时间
           max(server_time) as lst_tm   -- 当天末次展示时间
    from a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18
)t1;