/** 取弹窗用户数、点击用户数
create table dwm.dwm_flow_user_gdpr_message_1d(
     user_id bigint comment "用户id"
    ,event_name varchar(65533) comment "事件名"
    ,platform varchar(65533) comment "手机系统"
    ,os_version varchar(65533) comment "手机具体的系统版本例如 ios17,ios18等"
    ,sys_language varchar(65533) comment "系统语言"
    ,app_language varchar(65533) comment "界面语言"
    ,country_code varchar(65533) comment "国家代码"
    ,app_version varchar(65533) comment "app版本号"
    ,gdpr_result string comment "gdpr消息结果（同意-agree；拒绝-disagree）" -- 新增正确字段定义
    ,reg_tm string comment "注册日期（年月日-时分秒)"
    ,reg_days bigint comment "(事件时间-注册的日期）可以用来判断是否是新老用户"
    ,reg_device_id varchar(65533) comment "设备id"
    ,reg_country_code varchar(65533) comment "国家编码"
    ,reg_platform int comment "平台 1-安卓 2-ios"
    ,fst_unlock_sp_id bigint comment "首次解锁剧id"
    ,show_cnt bigint comment "展示次数"
    ,fst_tm string comment "当天首次展示时间"
    ,lst_tm string comment "当天末次展示时间"
    ,etl_tm string comment "清洗时间"
) comment 'gdpr展示,点击相关事件_轻度汇总表'
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
stored as parquet;
 */

with a as ( -- 去重
    select dt           -- 注册时间
         ,event_id     -- 事件ID
         ,event_name   -- 事件名称
         ,user_id      -- 用户ID
         ,event_extra  -- 扩展属性
         ,server_time  -- 参数上报事件
         ,platform     -- 手机系统  1-安卓 2-iOS
         ,os_version   -- 手机具体版本
         ,sys_language -- 系统语言
         ,app_language -- 界面语言
         ,country_code -- 国家编码
         ,app_version  -- app版本号
         ,u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id
    from(
            select dt           -- 注册时间
                 ,event_id     -- 事件ID
                 ,event_name   -- 事件名称
                 ,user_id      -- 用户ID
                 ,event_extra  -- 扩展属性
                 ,server_time  -- 参数上报事件
                 ,platform     -- 手机系统  1-安卓 2-iOS
                 ,os_version   -- 手机具体版本
                 ,sys_language -- 系统语言
                 ,app_language -- 界面语言
                 ,country_code -- 国家编码
                 ,app_version  -- app版本号
                 ,u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id
                 ,row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field) rn
            from (select * from dwd.dwd_flow_app_event_all_user
            where dt='${date_var}' and u_device_id is not null
              and event_name in ('gdpr_pop_show','gdpr_select')
              and user_id is not null) a
        ) a1
    where a1.rn=1
)

insert overwrite table dwm.`dwm_flow_user_gdpr_message_1d` partition(dt='${date_var}')
select
    a.user_id
     ,a.event_name
     ,a.platform
     ,a.os_version
     ,a.sys_language
     ,a.app_language
     ,a.country_code
     ,a.app_version
     ,get_json_object(a.event_extra,'$.action') as gdpr_result
     ,a.u_create_time as reg_tm
     ,datediff(a.dt, date(a.u_create_time)) as reg_days
     ,a.u_device_id as reg_device_id
     ,a.u_country_code as reg_country_code
     ,a.u_platform as reg_platform
     ,a.u_short_play_id as fst_unlock_sp_id
     ,count(1) as  recharge_show_cnt
     ,min(a.server_time) as fst_tm
     ,max(a.server_time) as lst_tm
     ,current_timestamp() as etl_tm
from a
where a.dt = '${date_var}'
group by
    a.user_id, a.event_name, a.platform, a.os_version,
    a.sys_language, a.app_language, a.country_code, a.app_version,
    get_json_object(a.event_extra,'$.action'),
    a.u_create_time, datediff(a.dt, date(a.u_create_time)),
    a.u_device_id, a.u_country_code, a.u_platform, a.u_short_play_id
;