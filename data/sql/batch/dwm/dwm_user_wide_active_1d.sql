
  
with act_user as (-- 要先去重
   select a.dt, 
       a.platform,
       a.user_id,
       a.event_id,
	   a.event_name,
	   a.os_version,
       a.sys_language,
       a.country_code,
	   a.app_language,
	   a.app_version, 
       a.event_extra,
	    u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
	   row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field ) as rk_desc,
       a.server_time --  数据上报时间 
 from dwd.dwd_flow_app_event_all_user  a 
where a.dt='${date_var}' and a.u_device_id is not null
and a.event_name in  ('app_start','app_launch','interactive','active','active_user')  

)

 insert overwrite table  dwm.`dwm_user_wide_active_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
select     
           a.event_name, 
		   a.user_id,
           cast(a.platform as int) platform,
		   a.os_version,a.sys_language,a.country_code,a.app_language,a.app_version,
	       get_json_object(a.event_extra,'$.level') as `level_num`, --    
	   get_json_object(a.event_extra,'$.level_type') as level_type,--   string
       get_json_object(a.event_extra,'$.ab_test_id') as  ab_test_id,  --  
       get_json_object(a.event_extra,'$.from') as `page_from`, --  string 
	   
	   a.u_create_time as reg_tm,
        datediff(a.dt,a.u_create_time) as reg_days,
        a.u_device_id as reg_device_id,
        a.u_country_code as reg_country_code,
        a.u_platform as reg_platform,
        a.u_short_play_id as fst_unlock_sp_id,
	   
	   count(1) as active_cnt,
       min(a.server_time)  as fst_tm, 
       max(a.server_time)  as lst_tm,
	    now() as etl_tm 
    from act_user a   
where rk_desc=1 
group by 1,2,3,4,5,6,7,8,9,10,11  ,12,13,14  ,15,16,17,18
  ;

 
 
/*


CREATE TABLE `dwm_user_wide_active_1d` (
  `event_name` varchar(65533)  COMMENT "事件名",
  `user_id` bigint  COMMENT "用户id",
  `platform` int  COMMENT "手机系统",
  `os_version` varchar(255)  COMMENT "操作系统版本",
  `sys_language` varchar(255)  COMMENT "手机系统语言",
  `country_code` varchar(255)  COMMENT "国家",
  `app_language` varchar(255)  COMMENT "界面语言 ",
  `app_version` varchar(255)  COMMENT "app版本号",
  `level_num` string  COMMENT "实验分组",
  `level_type` varchar(65533)  COMMENT "分组类别",
  `ab_test_id` string  COMMENT "AB实验ID（cms）",
  `page_from` varchar(65533)  COMMENT "页面来源",
  `reg_tm` string  COMMENT "用户注册时间",
  `reg_days` int  COMMENT "活跃时间与注册时间差",
  `reg_device_id` varchar(65533)  COMMENT "设备id",
  `reg_country_code` varchar(65533)  COMMENT "注册国家",
  `reg_platform` int  COMMENT "注册平台 1：android 2：ios 0:other",
  `fst_unlock_sp_id` int  COMMENT "首次解锁剧id",
  `active_cnt` int  COMMENT "活跃次数",
  `fst_tm` string  COMMENT "首次活跃时间",
  `lst_tm` string  COMMENT "末次活跃时间",
  `etl_tm` string  COMMENT "清洗时间"
  ) comment '用户活跃轻度汇总表，5个事件的'
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
  */