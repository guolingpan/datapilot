 
 
SET enable_spill = true;

-- ------------------------------
set query_timeout = 900;

  insert overwrite dwm.`dwm_flow_user_reel_show_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
select dt,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,
short_play_code,scene,module_id,module_name,type,ab_test_id,level_type,level_num,position_id,resource_bit_id,
audiences_recommend_id,tab_id,tab_name)) as md5_key,
	   
       platform,os_version,sys_language,app_language,country_code,app_version,short_play_code,
       scene,module_id,module_name,type,ab_test_id,level_type,level_num,position_id,resource_bit_id,audiences_recommend_id,tab_id,tab_name,
	   reg_tm,reg_days,
	   reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,
       show_cnt,
       fst_tm,
       lst_tm,
       now() as etl_tm --  清洗时间
from(

select     a.dt,
           b.user_id,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           a.short_play_code,
           a.scene,
           a.module_id,
		   a.module_name,
           a.type,
		   a.ab_test_id,
           a.level_type,
		   a.level_num,
           a.position_id,		   
		   a.resource_bit_id,
           a.audiences_recommend_id,
		   a.tab_id,
		   a.tab_name,
           b.create_time as reg_tm,
           datediff(a.dt,date(b.create_time)) as reg_days,
	   b.device_id as reg_device_id,
       b.country_code as reg_country_code,
       b.platform as reg_platform,
       b.short_play_id as fst_unlock_sp_id,
           count(1) as  show_cnt,-- 曝光次数
           min(server_time) as fst_tm , --  当天首次曝光时间
           max(server_time) as lst_tm   -- 当天末次曝光时间
    from  
	(select * from dwm.`dwm_flow_user_reel_show_1d_mid_mod0`	where  dt='${date_var}'
	union all 
	select * from dwm.`dwm_flow_user_reel_show_1d_mid_mod1` 	where  dt='${date_var}'
	union all 
	select * from dwm.`dwm_flow_user_reel_show_1d_mid_mod2`	where  dt='${date_var}'
	union all 
	select * from dwm.`dwm_flow_user_reel_show_1d_mid_mod3`	where  dt='${date_var}'
    union all 
	select * from dwm.`dwm_flow_user_reel_show_1d_mid_mod4`	where  dt='${date_var}'
	union all 
	select * from dwm.`dwm_flow_user_reel_show_1d_mid_mod5`	where  dt='${date_var}'
	) 
	a 
    inner join dim.dim_user_account_view b on a.user_id=b.user_id

group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27
) v
  ;
      
 
 /*
 
 
CREATE TABLE dwm.`dwm_flow_user_reel_show_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` varchar(65533) NULL COMMENT "手机系统（1：android 2：ios)",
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
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` bigint(20) NULL COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533) NULL COMMENT "设备id",
  `reg_country_code` varchar(65533) NULL COMMENT "注册国家",
  `reg_platform` int(11) NULL COMMENT "注册平台 1：android  2：iOS",
  `fst_unlock_sp_id` int(11) NULL COMMENT "首次解锁剧id",
  `show_cnt` bigint(20) NULL COMMENT "曝光次数",
  `fst_tm` datetime NULL COMMENT "当天首次曝光时间",
  `lst_tm` datetime NULL COMMENT "当天末次曝光时间",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "reel_show剧曝光轻度汇总表,(t-1)的数据"
PARTITION BY (`dt`)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 3 
PROPERTIES (
"bloom_filter_columns" = "reg_tm, user_id",
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);


*/
