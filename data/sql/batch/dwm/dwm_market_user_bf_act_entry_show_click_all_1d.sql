
with order_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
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
            a.server_time, --  数据上报时间
            u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
             row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field)   rnk
      from dwd.dwd_flow_app_event_all_user  a
      where a.dt='${date_var}'
      and a.event_name in  ('bf_act_entry_show_all','bf_act_entry_click_all') and a.u_device_id is not null
      ) a
      where rnk = 1
)


insert overwrite table dwm.`dwm_market_user_bf_act_entry_show_click_all_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

select
 a.user_id,
  a.event_name,
 a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version
,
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
,a.u_create_time reg_tm
,datediff(a.dt,a.u_create_time) as reg_days
,a.u_device_id as reg_device_id
,a.u_country_code as reg_country_code
,a.u_platform as reg_platform
,a.u_short_play_id as fst_unlock_sp_id
,count(1) as   show_click_cnt
,min(server_time) as fst_tm  --  当天首次推送时间
,max(server_time) as lst_tm   -- 当天末次推送时间
,now() as etl_tm
from order_info a
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24
 ;





/*


create table `dwm`.`dwm_market_user_bf_act_entry_show_click_all_1d`(
  `user_id` bigint comment '用户id',
  event_name string comment '事件名称',
  `platform` bigint comment '手机系统（androidios)',
  `os_version` varchar(65533) comment '手机具体的系统版本例如 ios17,ios18等',
  `sys_language` varchar(65533) comment '系统语言',
  `app_language` varchar(65533) comment '界面语言',
  `country_code` varchar(65533) comment '国家代码',
  `app_version` varchar(65533) comment 'app版本号',
  
  
  `scene` varchar(65533) comment '场景',
    `resource_bit_id` varchar(65533) comment '资源位id',
	  `module_id` varchar(65533) comment '首页各模块的位置id',
	    `position_id` varchar(65533) comment '位置id',
  `skip_type` varchar(65533) comment '跳转类型/内容类型	',
  `activity_name` varchar(65533) comment '活动名称',
    `activity_id` varchar(65533) comment '活动id',
	  `h5_address` varchar(65533) comment 'h5链接地址',
	    `audience_id` varchar(65533) comment '受众id',
  `short_play_code` int comment '剧id',
  
  `reg_tm` string comment '注册日期（年月日-时分秒)',
  `reg_days` int comment '(事件时间-注册的日期）可以用来判断是否是新老用户',
  `reg_device_id` varchar(65533) comment '设备id',
  `reg_country_code` varchar(65533) comment '国家编码',
  `reg_platform` int comment '平台 1-安卓 2-ios',
  `fst_unlock_sp_id` int comment '首次解锁剧id',
  `show_click_cnt` int comment '展示或点击次数',
  `fst_tm` string comment '推送首次展示时间',
  `lst_tm` string comment '推送末次展示时间',
  `etl_tm` string comment '清洗时间')
comment '资源位活动入口展示\点击埋点数据'
PARTITIONED BY (
  `dt` string COMMENT 'bf_act_entry_click_all bf_act_entry_show_all 事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
  
*/