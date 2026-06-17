




insert overwrite table ads.`ads_bi_reward_task_page_info_1d`	 partition(dt='${date_var}')   
select 
nvl(cast(platform as int),0),
nvl(country_code , ''),
nvl(app_version,   ''),
nvl(app_language,  ''), 
nvl(level_num,  ''), 
bitmap_agg(if(event_name='active',a.user_id,null)) as dau,
bitmap_agg(if(event_name='reward_click',a.user_id,null)) as reward_click_unt,
sum(if(event_name='reward_click',act_vnt,0)) as reward_click_cnt,
bitmap_agg(if(event_name='reward_show',a.user_id,null)) as reward_show_unt,
sum(if(event_name='reward_show',act_vnt,0)) as reward_show_cnt
,now() as etl_tm
from (
select dt ,user_id, 'active' as event_name,platform,app_version,app_language,country_code,level_num,count(1) as act_vnt 
from dwm.dwm_user_wide_active_1d 
where  dt='${date_var}'  
group by 1 ,2,3,4,5,6,7,8
union all 
select dt ,user_id,'reward_show' as  event_name,platform,app_version,app_language,country_code,level_num,sum(show_cnt) as act_vnt 
from  dwm.dwm_inter_user_reward_show_1d
where  dt='${date_var}'  
group by 1 ,2,3,4,5,6,7,8
union all 
select dt ,user_id, 'reward_click' as event_name,platform,app_version,app_language,country_code,level_num,sum(click_cnt) as act_vnt 
from  dwm.dwm_inter_user_reward_click_1d
where  dt='${date_var}'  
group by 1 ,2,3,4,5,6,7,8
) a 
group by 1,2,3,4,5;

	


		
		
		/*

  hive建表语句
CREATE TABLE ads.`ads_bi_reward_task_page_info_1d` (
  `platform` int  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `app_language` varchar(65533)  COMMENT "界面语言",
  level_num  varchar(65533)  COMMENT "实验分组",
  
 dau binary comment '活跃人数',
 reward_click_unt binary comment '任务入口点击人数',
   reward_click_cnt int comment '任务入口点击次数',
   reward_show_unt binary comment '进入任务页面人数',
   reward_show_cnt int comment '进入任务页面次数',
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "任务入口页面展示点击数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet ;




 sr建表


CREATE TABLE ads.`ads_bi_reward_task_page_info_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `platform` int(11)  COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `app_language` varchar(65533)  COMMENT "界面语言",
   level_num  varchar(65533)  COMMENT "实验分组",
  `dau` bitmap NULL COMMENT "活跃人数",
 
  `reward_click_unt` bitmap NULL COMMENT "任务入口点击人数",
  `reward_click_cnt` int(11) NULL COMMENT "任务入口点击次数",
  `reward_show_unt` bitmap NULL COMMENT "进入任务页面人数",
  `reward_show_cnt` int(11) NULL COMMENT "进入任务页面次数",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`, `platform`,country_code,app_version,app_language)
COMMENT "任务入口页面展示点击数据"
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