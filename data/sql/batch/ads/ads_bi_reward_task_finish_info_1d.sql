




insert overwrite table ads.`ads_bi_reward_task_finish_info_1d`	 partition(dt='${date_var}')   
select 
nvl(cast(platform as int),0),
nvl(country_code , ''),
nvl(app_version,   ''),
nvl(app_language,  ''), 
nvl(page_from, ''), 
nvl(scene,''),
nvl(level_num,''),
nvl(type,'')  as task_type,
nvl(task_name,''),
bitmap_agg(if(event_name='task_click',a.user_id,null)) as task_click_unt, -- 点击任务
sum(if(event_name='task_click',act_vnt,0)) as task_click_cnt,
bitmap_agg(if(event_name='task_finish',a.user_id,null)) as task_finish_unt,  -- 完成任务
sum(if(event_name='task_finish',act_vnt,0)) as task_finish_cnt
,now() as etl_tm
from (
select dt ,user_id,'task_click' as  event_name,type,task_name,platform,app_version,app_language,country_code,page_from,scene,level_num,
sum(click_cnt) as act_vnt 
from  dwm.dwm_inter_user_task_click_1d
where  dt='${date_var}'  
group by 1 ,2,3,4,5,6,7,8,9,10,11,12
union all 
select dt ,user_id, 'task_finish' as event_name,type,task_name,platform,app_version,app_language,country_code,page_from,scene,level_num,
sum(click_cnt) as act_vnt 
from  dwm.dwm_inter_user_task_finish_1d
where  dt='${date_var}'  
group by 1 ,2,3,4,5,6,7,8,9,10,11,12
) a 
group by 1,2,3,4,5,6,7,8,9;

	
	




		
		
		/*

  hive建表语句
CREATE TABLE ads.`ads_bi_reward_task_finish_info_1d` (
  `platform` int  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `app_language` varchar(65533)  COMMENT "界面语言",
  
     `page_from` varchar(65533)  COMMENT "前向来源",
  `scene` varchar(65533)  COMMENT "场景",
  `level_num` varchar(65533)  COMMENT "实验组",
  
    `task_type` varchar(65533)  COMMENT "任务模块",
  `task_name` varchar(65533)  COMMENT "任务名称",

 task_click_unt binary comment '任务点击人数',
   task_click_cnt int comment '任务点击次数',
   task_finish_unt binary comment '完成人数',
   task_finish_cnt int comment '完成次数',
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "任务点击完成数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet




 sr建表


CREATE TABLE ads.`ads_bi_reward_task_finish_info_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `platform` int(11)  COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `app_language` varchar(65533)  COMMENT "界面语言",
       `page_from` varchar(65533)  COMMENT "前向来源",
  `scene` varchar(65533)  COMMENT "场景",
  `level_num` varchar(65533)  COMMENT "实验组",
    `task_type` varchar(65533)  COMMENT "任务模块",
  `task_name` varchar(65533)  COMMENT "任务名称",
  `task_click_unt` bitmap NULL COMMENT "任务点击人数",
  `task_click_cnt` int(11) NULL COMMENT "任务点击次数",
  `task_finish_unt` bitmap NULL COMMENT "完成人数",
  `task_finish_cnt` int(11) NULL COMMENT "完成次数",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`, `platform`,country_code,app_version,app_language,page_from,scene,level_num,task_type,task_name)
COMMENT "任务点击完成数据"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`platform`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
*/