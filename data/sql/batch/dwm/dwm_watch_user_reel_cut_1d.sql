--  排序去重
with reel_cut as (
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
	     u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
	   row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field ) as rk_desc, 
       a.server_time --  数据上报时间 
 from dwd.dwd_flow_app_event_all_user  a 
where a.dt='${date_var}'
and a.event_name in ('reel_cut')   and a.u_device_id is not null
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
 )
 
 -- 动态分区写入
 -- insert overwrite  table dwm.dwm_watch_user_reel_cut_1d  partition(dt) 
 
 --  静态分区写入
 insert overwrite  table dwm.dwm_watch_user_reel_cut_1d  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
 select    a.user_id,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           cast(get_json_object(a.event_extra,'$.reel_id') as int) as short_play_code,
           cast(get_json_object(a.event_extra,'$.episode') as int) as episode,
           get_json_object(a.event_extra,'$.scene') as scene,
           get_json_object(a.event_extra,'$.type') as type,
		   get_json_object(a.event_extra,'$.ab_test_id') as ab_test_id,
           get_json_object(a.event_extra,'$.level_type') as level_type,
		   get_json_object(a.event_extra,'$.level') as level_num,	   
		   get_json_object(a.event_extra,'$.unlock_type') as unlock_type,
           get_json_object(a.event_extra,'$.lock_begin') as lock_begin,
  
  	    a.u_create_time as reg_tm,
           datediff(a.dt,a.u_create_time) as reg_days,
           a.u_device_id as reg_device_id,
           a.u_country_code as reg_country_code,
           a.u_platform as reg_platform,
           a.u_short_play_id as fst_unlock_sp_id,
  
      count(1) as  watch_cnt,-- 观看次数
	 -- 有效观看次数（观看时长>=5s的次数）,可以用来计算观看>=5s的用户数 count(distinct if(eff_watch_cnt>0,user_id,))
	  count( if (get_json_object(a.event_extra,'$.seconds') >=5,1,null)) as eff_watch_cnt ,
	  sum(get_json_object(a.event_extra,'$.seconds') ) as watch_times,  --  观看时长 
      min(server_time) as fst_watch_tm , --  当天首次观看时间
      max(server_time) as lst_watch_tm,   -- 当天末次观看时间
	  cast(current_timestamp() as string) as etl_tm 
     from reel_cut a   
	  inner join dim.dim_user_account_view b on a.user_id=b.user_id  
 where get_json_object(a.event_extra,'$.reel_id') >0       -- 过滤掉没有剧code的数据-------------
 
 and ((a.dt='${date_var}' and a.dt<='2026-02-02') or (a.dt='${date_var}' and a.dt>'2026-02-02' and get_json_object(a.event_extra,'$.seconds')<=3600*24))
 
    and rk_desc=1 
	group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19 ,20,21,22;




 /* 建表语句
 CREATE TABLE dwm.`dwm_watch_user_reel_cut_1d` (
  `user_id` bigint   COMMENT "用户id",
  `platform` varchar(65533)  COMMENT "手机系统（androidios)",
  `os_version` varchar(65533)  COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533)  COMMENT "系统语言",
  `app_language` varchar(65533)  COMMENT "界面语言",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `short_play_code` int  COMMENT "剧code",
  `episode` int  COMMENT "剧集（表示第几集）",
  `scene` varchar(65533)  COMMENT "播放场景",
  `type` varchar(65533)  COMMENT "类型 正片：positive 预告片：trailer",
  `ab_test_id` varchar(65533)  COMMENT "AB实验ID（cms）",
  `level_type` varchar(65533)  COMMENT "实验名",
  `level_num` varchar(65533)  COMMENT "实验分组",
  `unlock_type` varchar(65533)  COMMENT "解锁类型   1.全场免费看会员；2.限时折扣-购买全集  备注：1、同时存在两种解锁方式就都回传，格式1,2 ；2、两个类型都不属于就不传",
  `lock_begin` varchar(65533)  COMMENT "该用户该剧的付费卡点集数，即从第X集开始收费。例如某剧该用户的卡点集数是8，那就是不管看哪一集都回传8",
  `reg_tm` string  COMMENT "注册日期（年月日-时分秒)",
  `reg_days` int  COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533)  COMMENT "设备id",
  `reg_country_code` varchar(65533)  COMMENT "注册国家",
  `reg_platform` int  COMMENT "注册平台 1：android 2：ios 0:other",
  `fst_unlock_sp_id` int  COMMENT "首次解锁剧id",
  `watch_cnt` int  COMMENT "观看次数",
  `eff_watch_cnt` int  COMMENT "有效观看次数（观看时长>=5s的次数）",
  `watch_times` int  COMMENT "观看时长（单位S)",
  `fst_tm` string  COMMENT "当天首次观看时间",
  `lst_tm` string  COMMENT "当天末次观看时间",
  `etl_tm` string  COMMENT "清洗时间"
) 
comment '用户观看剧集reel_cut 轻度汇总表'
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
*/