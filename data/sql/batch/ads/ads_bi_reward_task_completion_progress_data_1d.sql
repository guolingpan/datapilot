 

 


with  act_user as (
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
             dwm.dwm_user_wide_active_1d a
         where a.dt ='${date_var}'
           and  a.event_name in  ('app_launch', 'app_start','interactive')

        ) v
    where  rk_desc =1
)
 
 
insert overwrite ads.ads_bi_reward_task_completion_progress_data_1d partition(dt ='${date_var}')
select a.user_type,a.platform,a.country_code,a.app_version, 
       bitmap_agg(a.user_id) as finish_unt,
       bitmap_agg(if(completion_progress=20,a.user_id,null)) as finish_1_unt,
      bitmap_agg(if(completion_progress=120,a.user_id,null)) as finish_2_unt,
	  bitmap_agg(if(completion_progress=180,a.user_id,null)) as finish_3_unt,
	  bitmap_agg(if(completion_progress=480,a.user_id,null)) as finish_4_unt,
	  bitmap_agg(if(completion_progress=900,a.user_id,null)) as finish_5_unt,
	  bitmap_agg(if(completion_progress=1200,a.user_id,null)) as finish_6_unt,
	  bitmap_agg(if(completion_progress=1800,a.user_id,null)) as finish_7_unt,
      now() as etl_tm
from act_user a 
inner join 
( select dt,user_id,completion_progress,count(1) from  dwm.dwm_inter_user_task_finish_1d  where dt ='${date_var}'  and `type`='watch_drama' 
group by 1,2,3
) b
 on a.user_id = b.user_id
group by 1,2,3,4;












 


/*

CREATE TABLE ads.ads_bi_reward_task_completion_progress_data_1d(
  user_type int comment '1：新用户，2：老用户',
  `platform` string COMMENT '平台 1 安卓 2iOS ',
  `country_code` string COMMENT '投放国家',
  `app_version` string COMMENT 'app版本',
  finish_unt   binary comment' 总点击看剧人数		',
  finish_1_unt binary comment' 第1阶段完成人数	    ',
 finish_2_unt binary comment' 第2阶段完成人数	    ',
 finish_3_unt binary comment' 第3阶段完成人数	    ',
 finish_4_unt binary comment' 第4阶段完成人数	    ',
 finish_5_unt binary comment' 第5阶段完成人数	    ',
  finish_6_unt binary comment' 第6阶段完成人数	    ',
  finish_7_unt binary comment' 第7阶段完成人数	    ',
  etl_tm string comment'清洗时间'
 )
  COMMENT "任务中心-看剧任务完成程度表"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
  

CREATE TABLE ads.`ads_bi_reward_task_completion_progress_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  user_type int(11) comment '1：新用户,2:老用户',
  `platform`  varchar(65533)   COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
    finish_unt   bitmap comment' 总点击看剧人数		',
  finish_1_unt bitmap comment' 第1阶段完成人数	    ',
 finish_2_unt bitmap comment' 第2阶段完成人数	    ',
 finish_3_unt bitmap comment' 第3阶段完成人数	    ',
 finish_4_unt bitmap comment' 第4阶段完成人数	    ',
 finish_5_unt bitmap comment' 第5阶段完成人数	    ',
  finish_6_unt bitmap comment' 第6阶段完成人数	    ',
  finish_7_unt bitmap comment' 第7阶段完成人数	    ',
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`,user_type, `platform`,country_code,app_version)
COMMENT "任务中心-看剧任务完成程度表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`platform`,country_code) BUCKETS 3 
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);

*/