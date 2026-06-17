/*

CREATE TABLE dwm.dwm_flow_user_reel_request_1d(
  `user_id` bigint COMMENT '用户id',
  `platform` varchar(65533) COMMENT '手机系统（androidios)',
  `os_version` varchar(65533) COMMENT '手机具体的系统版本例如 ios17,ios18等',
  `sys_language` varchar(65533) COMMENT '系统语言',
  `country_code` varchar(65533) COMMENT '国家代码',
  `app_language` varchar(65533) COMMENT '界面语言',
  `app_version` varchar(65533) COMMENT 'app版本号',
  `status` varchar(65533) COMMENT '成功：success,失败：fail',
  `short_play_code` int COMMENT '传剧关联的id',
  `episode` bigint COMMENT '记录剧集数值',
  `scene` bigint COMMENT '场景',
  `reg_tm` string COMMENT '注册日期（年月日-时分秒)',
  `reg_days` bigint COMMENT '(事件时间-注册的日期）可以用来判断是否是新老用户',
  `reg_device_id` varchar(65533) COMMENT '设备id',
  `reg_country_code` varchar(65533) COMMENT '国家编码',
  `reg_platform` bigint COMMENT '平台 1-安卓 2-ios',
  `fst_unlock_sp_id` bigint COMMENT '首次解锁剧id',
  `request_cnt` bigint COMMENT '拉剧展示次数',
  `fst_tm` string COMMENT '拉剧首次展示时间',
  `lst_tm` string COMMENT '拉剧末次展示时间',
  `etl_tm` string COMMENT '')
COMMENT '拉剧情景展示 '
PARTITIONED BY (
  `dt` string)




*/



insert overwrite dwm.`dwm_flow_user_reel_request_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

with order_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                a.u_create_time,a.u_device_id,a.u_country_code,a.u_platform,a.u_short_play_id,
                get_json_object(a.event_extra,'$.status')             as  `status`,
                cast(get_json_object(a.event_extra,'$.reel_id') as int)           as  short_play_code,
                cast(get_json_object(a.event_extra,'$.episode') as int)            as  episode,
                cast(get_json_object(a.event_extra,'$.scene')  as int)            as  scene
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
              a.u_create_time,a.u_device_id,a.u_country_code,a.u_platform,a.u_short_play_id,
               row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field) rnk
        from dwd.dwd_flow_app_event_all_user  a
        where a.dt='${date_var}'
        and a.event_name in  ('reel_request') and a.u_device_id is not null
      ) a
      where rnk = 1
)


select
 a.user_id,
 a.platform, a.os_version, a.sys_language, a.country_code, a.app_language, a.app_version,
 a.`status`,a.short_play_code,a.episode,a.scene
,a.u_create_time reg_tm
,datediff(a.dt,a.u_create_time) as reg_days
,a.u_device_id as reg_device_id
,a.u_country_code as reg_country_code
,a.u_platform as reg_platform
,a.u_short_play_id as fst_unlock_sp_id
,sum(1)  show_cnt
,min(server_time) as fst_watch_tm  --  当天首次拉剧时间
,max(server_time) as lst_watch_tm   -- 当天末次拉剧时间
,now() as etl_tm
from order_info a
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17
 ;
