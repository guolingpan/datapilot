



  insert overwrite table ads.`ads_bi_reward_task_type_data_1d`	 partition(dt='${date_var}')   
select
a.user_type,
a.platform,
a.country_code,
a.app_version,
a.task_id,
a.type,
a.task_name,
bitmap_agg( a.user_id) as task_click_unt,
sum(a.click_cnt) as task_click_cnt,
bitmap_agg(e.user_id) as finish_unt ,
sum(e.finish_cnt) as finish_cnt,
now() as etl_tm
 from (
select  
a.dt ,
if(a.dt=to_date(a.reg_tm) ,1,2) as user_type ,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other') country_code,
nvl(a.app_version,'other') app_version,
nvl(a.task_id,'other') task_id,
nvl(a.type,'other') type,
nvl(a.task_name,'other') task_name,
user_id,
sum(click_cnt) as click_cnt 
from dwm.dwm_inter_user_task_click_1d  a 
where  dt='${date_var}'
group by 1,2,3,4,5,6,7,8,9
) a
left join 
-- 任务完成 
(
select dt ,user_id ,
if(a.dt=to_date(a.reg_tm) ,1,2) as user_type ,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other') country_code,
nvl(a.app_version,'other') app_version,
nvl(a.task_id,'other')task_id,
nvl(a.type,'other') type,
nvl(a.task_name,'other') task_name,
 sum(click_cnt) as finish_cnt   from dwm.dwm_inter_user_task_finish_1d a 
where dt='${date_var}' group by 1 ,2,3,4,5,6,7,8,9 ) e 
on a.dt=e.dt and a.user_id =e.user_id and a.type =e.type --  and a.task_id =e.task_id
 and a.task_name =e.task_name 
and a.user_type =e.user_type and a.platform =e.platform and a.country_code =e.country_code and a.app_version =e.app_version 
group by 1,2,3,4,5,6,7
;




/*
with  task_click as (
select dt ,
user_type,
platform,
country_code,
app_version,
user_id
 from 
(select  
a.dt ,
if(a.dt=to_date(a.reg_tm) ,1,2) as user_type ,
a.platform,
a.country_code,
a.app_version,
a.user_id,
row_number()over(partition by a.user_id order by a.lst_tm desc ) as rk_desc 
from 
dwm.dwm_inter_user_task_click_1d a 
where a.dt ='${date_var}'
) v 
where  rk_desc =1 
) 

 
 --   汇总 
 insert overwrite table ads.`ads_bi_reward_task_type_data_1d`	 partition(dt='${date_var}')   
select
a.user_type,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other'),
nvl(a.app_version,'other'),
b.task_id,
b.type,
b.task_name,
count(distinct b.user_id) as task_click_unt,
sum(click_cnt) as task_click_cnt,
bitmap_agg(e.user_id) as finish_unt ,
sum(e.finish_cnt) as finish_cnt
now() as etl_tm
 from 
task_click a 
left join 
(select dt,user_id,type,task_id,task_name,sum(click_cnt) as click_cnt 
from dwm.dwm_inter_user_task_click_1d  dt='${date_var}'
group by 1,2,3,4,5)
b 
on a.dt=b.dt and a.user_id=b.user_id 

left join 
-- 任务完成 
(select dt ,user_id , sum(click_cnt) as finish_cnt   from dwm.dwm_inter_user_task_finish_1d 
where dt='${date_var}' group by 1 ,2) e 
on a.dt=e.dt and a.user_id =e.user_id 
group by 1,2,3,4,5,6,7
;


 */
 
 
 
 

		
		
		/*

  hive建表语句




CREATE TABLE ads.`ads_bi_reward_task_type_data_1d` (
user_type int comment '1：新用户,2:老用户',
  `platform` string  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
    `task_id` string  COMMENT "任务Id",
   `type` varchar(65533)  COMMENT "任务类型",
  `task_name` varchar(65533)  COMMENT "任务名称",

      task_click_unt binary comment '任务点击人数',
   task_click_cnt int comment '任务点击次数',
      finish_unt binary comment '完成任务人数',
   finish_cnt int comment '完成任务次数',
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "任务中心-分任务完成情况数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet




 sr建表

 
CREATE TABLE ads.`ads_bi_reward_task_type_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  user_type int(11) comment '1：新用户,2:老用户',
  `platform`  varchar(65533)   COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
    `task_id` string  COMMENT "任务Id",
   `type` varchar(65533)  COMMENT "任务类型",
  `task_name` varchar(65533)  COMMENT "任务名称",
 
      task_click_unt bitmap comment '任务点击人数',
   task_click_cnt int(11) comment '任务点击次数',
      finish_unt bitmap comment '完成任务人数',
   finish_cnt int(11) comment '完成任务次数',
  
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`,user_type, `platform`,country_code,app_version,task_id,type,task_name)
COMMENT "任务中心-分任务完成情况数据"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(user_type) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
 
*/




