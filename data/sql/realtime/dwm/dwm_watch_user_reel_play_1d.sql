 


-- module_type    埋点文档里没有
-- short_play_id  埋点文档里没有 
-- module_id    模块id
-- 
-- 
-- position_id  模块中剧位置id 

 
 
SET enable_spill = true;

-- ------------------------------
set query_timeout = 900;

  insert overwrite dwm.`dwm_watch_user_reel_play_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
select dt,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,
       short_play_code,episode,scene,is_free,page_from,type,ab_test_id,level_type,level_num,logic,unlock_type,lock_begin,module_name,speed_level)) as md5_key,
	   
       platform,os_version,sys_language,app_language,country_code,app_version,short_play_code,episode,
       scene,is_free,page_from,type,ab_test_id,level_type,level_num,logic,unlock_type,lock_begin,module_name,speed_level,
	   reg_tm,reg_days,
	   reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,
       watch_cnt,
       fst_watch_tm,
       lst_watch_tm,
       now() as etl_tm --  清洗时间
from(

select     a.dt,
           b.user_id,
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
		   a.module_name,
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
	(select * from dwm.`dwm_watch_user_reel_play_1d_mid_mod0` 	where  dt='${date_var}'
	union all 
	select * from dwm.`dwm_watch_user_reel_play_1d_mid_mod1` 	where  dt='${date_var}'
	)  a 
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
	where  a.dt='${date_var}'
group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28
) v
  ;


 
 
 
 
 
 /*
 
 旧的脚本 
  insert overwrite dwm.`dwm_watch_user_reel_play_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
with reel_play as (-- 要先去重
   select a.dt, 
       a.platform,
       a.user_code,
	   a.os_version,
       a.sys_language,
       a.country_code,
	   a.app_language,
	   a.app_version, 
       a.event_extra,
       a.server_time --  数据上报时间 
 from dwd.dwd_flow_app_event_all_view  a 
where a.dt='${date_var}'
and a.event_name in ('reel_play')  
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name,a.user_code order by a.server_time ) =1
 
)

select dt,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,
       short_play_code,episode,scene,is_free,page_from,type,ab_test_id,level_type,level_num,logic,unlock_type,lock_begin,module_name,speed_level)) as md5_key,
	   
       platform,os_version,sys_language,app_language,country_code,app_version,short_play_code,episode,
       scene,is_free,page_from,type,ab_test_id,level_type,level_num,logic,unlock_type,lock_begin,module_name,speed_level,
	   reg_tm,reg_days,
       watch_cnt,
       fst_watch_tm,
       lst_watch_tm,
       now() as etl_tm --  清洗时间
from(

select     a.dt,
           b.user_id,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           get_json_object(event_extra,'$.reel_id') as short_play_code,
           get_json_object(event_extra,'$.episode') as episode,
           get_json_object(event_extra,'$.scene') as scene,
           get_json_object(event_extra,'$.is_free') as is_free,
		   get_json_object(event_extra,'$.from') as page_from,
           get_json_object(event_extra,'$.type') as type,
		   get_json_object(event_extra,'$.ab_test_id') as ab_test_id,
           get_json_object(event_extra,'$.level_type') as level_type,
		   get_json_object(event_extra,'$.level') as level_num,
           get_json_object(event_extra,'$.logic') as logic,		   
		   get_json_object(event_extra,'$.unlock_type') as unlock_type,
           get_json_object(event_extra,'$.lock_begin') as lock_begin,
		   get_json_object(event_extra,'$.module_name') as module_name,
		   get_json_object(event_extra,'$.speed_level') as  speed_level,
           b.create_time as reg_tm,
           datediff(a.dt,date(b.create_time)) as reg_days,
           count(1) as  watch_cnt,-- 观看次数
           min(server_time) as fst_watch_tm , --  当天首次观看时间
           max(server_time) as lst_watch_tm   -- 当天末次观看时间
    from reel_play a 
    inner join dim.dim_user_account_view b on a.user_code=b.user_code
group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24
) v where short_play_code >0  -- 过滤掉没有剧code的数据-------------
  ;




CREATE TABLE dwm.dwm_watch_user_reel_play_1d
(
    dt          date not null comment '日期(事件时间）',
    user_id            bigint(20) not null comment '用户id',
    md5_key            string not null comment 'md5_key',
    platform        string comment '手机系统（android\ios)',
    os_version         string comment '手机具体的系统版本例如 ios17,ios18等',
    sys_language       string comment '系统语言',
    app_language       string comment '界面语言',
    country_code       string comment '国家代码',
    app_version        string comment 'app版本号',
    short_play_code    int(11)  comment "剧code",
    episode            int(11) comment"剧集（表示第几集）",
    scene              string comment"播放场景",
    is_free            int(11) comment "该集是否免费还是付费（1：付费 0：免费）",
    page_from          string comment "前向来源",
    type               string   comment "类型 正片：positive 预告片：trailer",
    ab_test_id         int(11) NULL COMMENT "AB实验ID（cms）",
    level_type         varchar(65533) NULL COMMENT "实验名",
    level_num          string NULL COMMENT "实验分组",
    logic              string  COMMENT " 进剧的逻辑  从某个位置直接进入剧:nature  A剧结束进入随机推荐B剧:random A剧结束进入合并推荐B剧:merge（意思是如果这部剧的曝光是通过合并剧逻辑来的则上报）",
    unlock_type        string comment "解锁类型   1.全场免费看会员；2.限时折扣-购买全集  备注：1、同时存在两种解锁方式就都回传，格式1,2 ；2、两个类型都不属于就不传",
    lock_begin         string comment "该用户该剧的付费卡点集数，即从第X集开始收费。例如某剧该用户的卡点集数是8，那就是不管看哪一集都回传8",
    module_name        string  comment "首页模块名称",
    speed_level        string  comment  "播放速度  ",
    reg_tm             datetime comment '注册日期（年月日-时分秒)',
    reg_days           int(11) comment '广告解锁留存天数（针对注册的日期）可以用来判断是否是新老用户',
	watch_cnt          int(11) comment '观看次数',
    fst_tm             datetime comment '当天首次观看时间',
    lst_tm             datetime comment '当天末次观看时间',
    etl_tm             datetime comment '清洗时间'
) ENGINE = OLAP primary KEY(dt,user_id,md5_key)
COMMENT "用户观看剧集reel_play 轻度汇总表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(user_id) BUCKETS 3
PROPERTIES (
"compression" = "ZSTD",
"bloom_filter_columns" = "reg_tm,reg_days",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false"
);

*/






