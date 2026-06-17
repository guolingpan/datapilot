/*

CREATE TABLE `dwm`.`dwm_market_user_push_info_1d`(
  `user_id` bigint COMMENT '用户id',
  `platform` bigint COMMENT '手机系统（androidios)',
  `os_version` varchar(65533) COMMENT '手机具体的系统版本例如 ios17,ios18等',
  `sys_language` varchar(65533) COMMENT '系统语言',
  `app_language` varchar(65533) COMMENT '界面语言',
  `country_code` varchar(65533) COMMENT '国家代码',
  `app_version` varchar(65533) COMMENT 'app版本号',
  `push_id` varchar(65533) COMMENT 'Push的id',
  `title` varchar(65533) COMMENT '标题',
  `content` varchar(65533) COMMENT '内容',
  `short_play_code` bigint COMMENT '剧id',
  `reg_tm` string COMMENT '注册日期（年月日-时分秒)',
  `reg_days` bigint COMMENT '(事件时间-注册的日期）可以用来判断是否是新老用户',
  `reg_device_id` varchar(65533) COMMENT '设备id',
  `reg_country_code` varchar(65533) COMMENT '国家编码',
  `reg_platform` bigint COMMENT '平台 1-安卓 2-ios',
  `fst_unlock_sp_id` bigint COMMENT '首次解锁剧id',
  `push_send_cnt` bigint COMMENT 'push_send事件数',
  `push_open_cnt` bigint COMMENT 'push_open事件数',
  `fst_tm` string COMMENT '推送首次展示时间',
  `lst_tm` string COMMENT '推送末次展示时间',
  `etl_tm` string COMMENT '')
COMMENT '推送事件表'
PARTITIONED BY (
  `dt` string)



*/



insert overwrite dwm.`dwm_market_user_push_info_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

with order_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                get_json_object(a.event_extra,'$.push_id')          as  `push_id`,
                get_json_object(a.event_extra,'$.title')              as  title,
                get_json_object(a.event_extra,'$.content')            as  content,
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
      and a.event_name in  ('push_send','push_open') and a.u_device_id is not null
      ) a
      where rnk = 1
)


select
 a.user_id,
 a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version
,a.push_id
,a.title
,a.content
,a.short_play_code
,a.u_create_time reg_tm
,datediff(a.dt,a.u_create_time) as reg_days
,a.u_device_id as reg_device_id
,a.u_country_code as reg_country_code
,a.u_platform as reg_platform
,a.u_short_play_id as fst_unlock_sp_id
,sum(if(event_name = 'push_send',1,0))  push_send_cnt
,sum(if(event_name = 'push_open',1,0))  push_open_cnt
,min(server_time) as fst_watch_tm  --  当天首次推送时间
,max(server_time) as lst_watch_tm   -- 当天末次推送时间
,now() as etl_tm
from order_info a
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17
 ;
