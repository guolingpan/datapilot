 
  
 
set query_timeout = 900;
set enable_spill = true;

  
   insert overwrite dwm.`dwm_watch_user_playback_progress_track_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
select dt,
       user_id,
	  
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,
       short_play_code,episode,scene,is_free,page_from,type,ab_test_id,level_type,level_num,logic,unlock_type,lock_begin,watch_progress_percent,speed_level)) as md5_key,
	   
       platform,os_version,sys_language,app_language,country_code,app_version,short_play_code,episode,
       scene,is_free,page_from,type,ab_test_id,level_type,level_num,logic,unlock_type,lock_begin,watch_progress_percent,speed_level,
	   reg_tm,reg_days, reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,
       watch_cnt,
       fst_watch_tm,
       lst_watch_tm,
       now() as etl_tm --  清洗时间
from(

select     a.dt,
           a.user_id,
		  
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           a.short_play_code,
           a.episode,
           a.scene,
           a.is_free,
		   a.page_from,
           a.type,
		   a.ab_test_id,
           a.level_type,
		   a.level_num,
           a.logic,		   
		   a.unlock_type,
           a.lock_begin,
		   a.watch_progress_percent,
		   a.speed_level,
           b.create_time as reg_tm,
           datediff(a.dt,date(b.create_time)) as reg_days,
	   b.device_id as reg_device_id,
       b.country_code as reg_country_code,
       b.platform as reg_platform,
       b.short_play_id as fst_unlock_sp_id,
           count(1) as  watch_cnt,-- 观看次数
           min(server_time) as fst_watch_tm , --  当天首次观看时间
           max(server_time) as lst_watch_tm   -- 当天末次观看时间
    from 
	(select * from dwm.`dwm_watch_user_playback_progress_track_1d_mid_mod0` 	where  dt='${date_var}'
	union all 
	select * from dwm.`dwm_watch_user_playback_progress_track_1d_mid_mod1` 	where  dt='${date_var}'
		union all 
	select * from dwm.`dwm_watch_user_playback_progress_track_1d_mid_mod2` 	where  dt='${date_var}'
) a 
    inner join dim.dim_user_account_view b on a.user_id=b.user_id

group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28
) v where short_play_code >0  and   watch_progress_percent<101 -- 过滤掉没有剧code 和 播放进度大于101的数据 -- ----
  ;


 

  /*
  
CREATE TABLE dwm.`dwm_watch_user_playback_progress_track_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` varchar(65533) NULL COMMENT "手机系统（androidios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
  `short_play_code` int(11) NULL COMMENT "剧code",
  `episode` int(11) NULL COMMENT "剧集（表示第几集）",
  `scene` varchar(65533) NULL COMMENT "播放场景",
  `is_free` int(11) NULL COMMENT "该集是否免费还是付费（1：付费 0：免费）",
  `page_from` varchar(65533) NULL COMMENT "前向来源",
  `type` varchar(65533) NULL COMMENT "类型 正片：positive 预告片：trailer",
  `ab_test_id` varchar(65533) NULL COMMENT "AB实验ID（cms）",
  `level_type` varchar(65533) NULL COMMENT "实验名",
  `level_num` varchar(65533) NULL COMMENT "实验分组",
  `logic` varchar(65533) NULL COMMENT " 进剧的逻辑  从某个位置直接进入剧:nature  A剧结束进入随机推荐B剧:random A剧结束进入合并推荐B剧:merge（意思是如果这部剧的曝光是通过合并剧逻辑来的则上报）",
  `unlock_type` varchar(65533) NULL COMMENT "解锁类型   1.全场免费看会员；2.限时折扣-购买全集  备注：1、同时存在两种解锁方式就都回传，格式1,2 ；2、两个类型都不属于就不传",
  `lock_begin` varchar(65533) NULL COMMENT "该用户该剧的付费卡点集数，即从第X集开始收费。例如某剧该用户的卡点集数是8，那就是不管看哪一集都回传8",
  `watch_progress_percent` decimal(10, 6) NULL COMMENT "播放进度（百分比）",
  `speed_level` varchar(65533) NULL COMMENT "播放速度  ",
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` int(11) NULL COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `watch_cnt` int(11) NULL COMMENT "观看次数",
  `fst_tm` datetime NULL COMMENT "当天首次观看时间",
  `lst_tm` datetime NULL COMMENT "当天末次观看时间",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
PRIMARY KEY(`dt`, `user_id`,  `md5_key`)
COMMENT "用户观看剧集播放进度  playback_progress_track 轻度汇总表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 3 
PROPERTIES (
"bloom_filter_columns" = "reg_days, reg_tm",
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
*/