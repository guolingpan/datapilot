set query_timeout = 900;  

SET enable_spill = true;

 
 
  
  insert overwrite dwm.`dwm_user_wide_active_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
 select 
 dt,  
md5(concat_ws('-', event_name,user_id,platform,os_version,sys_language,country_code,app_language,app_version,model,level_num,level_type,
   ab_test_id,page_from 
   )) as md5_key,
 event_name, user_id, platform, os_version, sys_language, country_code, app_language, app_version,model, level_num, level_type, ab_test_id, page_from,
 reg_tm, reg_days, reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,
 active_cnt, fst_tm, lst_tm, 
 now() as etl_tm 
 from (
select a.dt, 
       a.event_name, 
       b.user_id,
       a.platform,
       a.os_version,
       a.sys_language,
       a.country_code,
       a.app_language,
	   a.app_version,
	   a.model,
	   a.level_num,
	   a.level_type,
	   a.ab_test_id,
	   a.page_from,
	   b.create_time as reg_tm, -- 用户注册时间 
	   datediff(a.dt,date(b.create_time)) as reg_days ,-- 活跃时间与注册时间差  
	   b.device_id as reg_device_id,
       b.country_code as reg_country_code,
       b.platform as reg_platform,
       b.short_play_id as fst_unlock_sp_id,
	   count(1) as active_cnt,
       min(a.server_time)  as fst_tm, 
       max(a.server_time)  as lst_tm
        
from  dwm.`dwm_user_wide_active_1d_mid` a
   inner join 
--  关联账户表--- 
dim.dim_user_account_view b 
on a.user_id=  b.user_id
where   a.dt='${date_var}'
group by 1,2,3,4,5,6,7,8,9,10,11  ,12,13,14  ,15,16,17,18,19,20
) a ;
 
 
 
 
 /*
建表语句
 
 drop table  dwm.`dwm_user_wide_active_1d`;

CREATE TABLE dwm.`dwm_user_wide_active_1d` (
  `dt` date NOT NULL COMMENT "事件分区",
    `md5_key`   string not null  comment '主键',
  `event_name` varchar(65533)   NULL COMMENT "事件名",
  `user_id` bigint(20)   NULL COMMENT "用户id",
  `platform` varchar(255) NULL COMMENT "手机系统",
  `os_version` varchar(255) NULL COMMENT "操作系统版本",
  sys_language varchar(255) NULL COMMENT "手机系统语言",
  `country_code` varchar(255) NULL COMMENT "国家",
  `app_language` varchar(255) NULL COMMENT "界面语言 ",
  app_version varchar(255) NULL COMMENT "app版本号",
  level_num int(11) NULL COMMENT "实验分组",
  `level_type` varchar(65533) NULL COMMENT "分组类别",
  ab_test_id int(11) NULL COMMENT "AB实验ID（cms）",
  page_from varchar(65533) NULL COMMENT "页面来源",
  `reg_tm` datetime NULL COMMENT "用户注册时间",
  `reg_days` int(11) NULL COMMENT "活跃时间与注册时间差",
  `active_cnt` int(11) NULL COMMENT "活跃次数",
  `fst_tm` datetime NULL COMMENT "首次活跃时间",
  `lst_tm` datetime NULL COMMENT "末次活跃时间",
  `etl_tm` datetime NULL COMMENT "清洗时间",
  index index_event (`event_name`) using bitmap comment 'index_event'
) ENGINE=OLAP 
PRIMARY KEY(`dt`, md5_key)
COMMENT "用户活跃轻度汇总表，5个事件的"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(md5_key) BUCKETS 3 
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"bloom_filter_columns" = "reg_tm,user_id",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);

*/