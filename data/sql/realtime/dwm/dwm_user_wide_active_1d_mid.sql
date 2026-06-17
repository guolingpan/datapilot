
SET enable_spill = true;
 
-- ------------------------------
set query_timeout = 900;

 insert overwrite dwm.`dwm_user_wide_active_1d_mid`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
  select     a.dt,
           a.user_id,
		   a.event_id,
		   a.event_name,
		   a.server_time,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,model,
	        cast(parse_json(event_extra) -> 'level' as string) as level_num,
		     cast(parse_json(event_extra) -> 'level_type' as string) as level_type,
		     cast(parse_json(event_extra) -> 'ab_test_id' as string) as ab_test_id,
			   cast(parse_json(event_extra) -> 'from' as string) as page_from
   from ( select a.dt, 
       a.platform,
       a.user_id,
       a.event_id,
	   a.event_name,
	   a.os_version,
       a.sys_language,
       a.country_code,
	   a.app_language,
	   a.app_version, 
	   a.model,
       a.event_extra,
       a.server_time --  数据上报时间 
 from dwd.dwd_flow_app_event_all_view  a 
where a.dt='${date_var}'
and a.event_name in  ('app_start','app_launch','interactive','active','active_user')     
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
) a 


 




/*

drop table dwm.dwm_user_wide_active_1d_mid;

CREATE TABLE dwm.`dwm_user_wide_active_1d_mid` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `event_id` varchar(65533) NOT NULL COMMENT "事件id",
  `event_name` varchar(65533) NOT NULL COMMENT "事件名称",
  `server_time` datetime NULL COMMENT "观看时间",
  `platform` varchar(65533) NULL COMMENT "手机系统（android，ios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
  `level_num` varchar(65533) NULL COMMENT "实验分组",
  `level_type` varchar(65533) NULL COMMENT "实验名",
  `ab_test_id` varchar(65533) NULL COMMENT "AB实验ID（cms）",
  `page_from` varchar(65533) NULL COMMENT "页面来源"
) ENGINE=OLAP 
DUPLICATE KEY(`dt`, `user_id`, `event_id`, `event_name`)
COMMENT "用户活跃轻度汇总表 中间表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 3 
PROPERTIES (
"bloom_filter_columns" = "user_id",
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"partition_live_number" = "5",
"replicated_storage" = "true",
"replication_num" = "3"
);


*/

   