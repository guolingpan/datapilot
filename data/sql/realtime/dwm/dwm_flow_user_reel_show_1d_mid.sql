SET enable_spill = true;

SET spill_mode =    "auto" ;

-- ------------------------------
set query_timeout = 900;

   insert overwrite dwm.`dwm_flow_user_reel_show_1d_mid`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
with reel_show as (-- 要先去重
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
       a.server_time --  数据上报时间 
 from dwd.dwd_flow_app_event_all_view  a 
where a.dt='${date_var}'
and a.event_name in ('reel_show')  
 -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
 
)

select     a.dt,
           a.user_id,
		   a.event_id,
		   a.server_time,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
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
	   now() as etl_tm
    from reel_show a   
 
  ;


 /*
CREATE TABLE dwm.`dwm_flow_user_reel_show_1d_mid` (
  `dt` date NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NULL COMMENT "用户id",
  `event_id` varchar(65533) NULL COMMENT "事件id",
  `server_time` datetime NULL COMMENT "曝光时间",
  `platform` varchar(65533) NULL COMMENT "手机系统（1:android 2:ios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
`short_play_code` bigint(20) NULL COMMENT "剧code",
  `scene` varchar(65533) NULL COMMENT "播放场景",
  `module_id` bigint(20) NULL COMMENT "模块id",
  `module_name` varchar(65533) NULL COMMENT "模块名",
  `type` varchar(65533) NULL COMMENT "类型 正片：positive 预告片：trailer",
  `ab_test_id` varchar(65533) NULL COMMENT "AB实验ID（cms）",
  `level_type` varchar(65533) NULL COMMENT "实验名",
  `level_num` varchar(65533) NULL COMMENT "实验分组",
  `position_id` varchar(65533) NULL COMMENT "模块中剧位置id",
  `resource_bit_id` varchar(65533) NULL COMMENT "上报后台资源位的id（自增序列id）",
  `audiences_recommend_id` varchar(65533) NULL COMMENT "受众规则id",
  `tab_id` bigint(20) NULL COMMENT "tab栏id",
  `tab_name` varchar(65533) NULL COMMENT "tab栏名称",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
DUPLICATE KEY(`dt`, `user_id`, `event_id`)
COMMENT "reel_show剧曝光_去重"
PARTITION BY (`dt`)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 1 
PROPERTIES (
"bloom_filter_columns" = "user_id",
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);


*/





