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



 insert overwrite table ads.`ads_bi_reward_check_in_data_1d`	 partition(dt='${date_var}')   

select
a.user_type,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other'),
nvl(a.app_version,'other'),
bitmap_agg( a.user_id) as dau ,
bitmap_agg( b.user_id ) AS  reward_show_unt,
sum(b.show_cnt) as reward_show_cnt,
bitmap_agg( c.user_id ) AS  check_in_unt,
    bitmap_agg( CASE WHEN c.`day` = 1 THEN c.user_id END) AS check_1d_unt,
    bitmap_agg( CASE WHEN c.`day` = 2 THEN c.user_id END) AS check_2d_unt,
    bitmap_agg( CASE WHEN c.`day` = 3 THEN c.user_id END) AS check_3d_unt,
    bitmap_agg( CASE WHEN c.`day` = 4 THEN c.user_id END) AS check_4d_unt,
    bitmap_agg( CASE WHEN c.`day` = 5 THEN c.user_id END) AS check_5d_unt,
    bitmap_agg( CASE WHEN c.`day` = 6 THEN c.user_id END) AS check_6d_unt,
    bitmap_agg( CASE WHEN c.`day` = 7 THEN c.user_id END) AS check_7d_unt,
 bitmap_agg( d.user_id ) AS  double_reward_click_unt,  
 bitmap_agg( e.user_id ) AS  double_reward_finish_unt,  
now() as etl_tm
 from 
act_user a 

left join 
--  进入任务页面 
(select dt ,user_id , sum(show_cnt) as show_cnt   from dwm.dwm_inter_user_reward_show_1d 
where dt='${date_var}' group by 1 ,2 ) b 
on a.dt=b.dt and a.user_id =b.user_id 

left join 
--  点击签到的
(select dt ,user_id,`day` from 
dwm.dwm_inter_user_check_in_click_1d where dt='${date_var}' group by 1 ,2,3) c 
on a.dt=c.dt and a.user_id =c.user_id 
 
 left join 
 ( -- -点击看剧翻倍人数---------
select dt ,user_id  from dwd.dwd_flow_app_event_all_user  a
where a.dt='${date_var}' and a.u_device_id is not null and a.event_name in ('check_in_double_reward_click') group by 1,2 
 union all 
 select dt ,user_id  from dwd.dwd_flow_app_event_all_user  a
where a.dt='${date_var}' and a.u_device_id is not null and a.event_name in ('check_in_double_reward_button_click') group by 1,2 ) d 
on a.dt=d.dt and a.user_id =d.user_id 
left join 
(select dt ,user_id  from dwd.dwd_flow_app_event_all_user  a
where a.dt='${date_var}' and a.u_device_id is not null and a.event_name in ('check_in_double_reward_finish') group by 1,2 ) e 
on a.dt=e.dt and a.user_id =e.user_id 
group by 1,2,3,4
;







/*

CREATE TABLE ads.ads_bi_reward_check_in_data_1d(
  user_type int comment '1：新用户，2：老用户',
  `platform` string COMMENT '平台 1 安卓 2iOS ',
  `country_code` string COMMENT '投放国家',
  `app_version` string COMMENT 'app版本',
  dau binary comment 'dau',
  reward_show_unt binary comment '进入任务页面用户数',
   reward_show_cnt int comment '进入任务页面次数',
	check_in_unt binary comment "签到用户数",
	check_1d_unt binary comment "签到1日用户数",
 check_2d_unt binary comment "签到2日用户数"  ,
 check_3d_unt binary comment "签到3日用户数"  ,
 check_4d_unt binary comment "签到4日用户数"  ,
 check_5d_unt binary comment "签到5日用户数"  ,
 check_6d_unt binary comment "签到6日用户数"  ,
 check_7d_unt binary comment "签到7日用户数"  ,
  double_reward_click_unt binary comment   "点击看剧翻倍人数",                          
 double_reward_finish_unt binary comment "成功看完剧领取奖励人数",
etl_tm string comment'清洗时间'
 )
  COMMENT "任务中心-签到数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet




CREATE TABLE ads.`ads_bi_reward_check_in_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  user_type int(11) comment '1：新用户,2:老用户',
  `platform`  varchar(65533)   COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
 dau bitmap comment 'dau',
   reward_show_unt bitmap comment '进入任务页面用户数',
   reward_show_cnt int comment '进入任务页面次数',
	check_in_unt bitmap comment "签到用户数",
	check_1d_unt bitmap comment "签到1日用户数"   ,
 check_2d_unt bitmap comment "签到2日用户数"      ,
 check_3d_unt bitmap comment "签到3日用户数"      ,
 check_4d_unt bitmap comment "签到4日用户数"      ,
 check_5d_unt bitmap comment "签到5日用户数"      ,
 check_6d_unt bitmap comment "签到6日用户数"      ,
 check_7d_unt bitmap comment "签到7日用户数"      ,
  double_reward_click_unt bitmap comment   "点击看剧翻倍人数",                          
 double_reward_finish_unt bitmap comment "成功看完剧领取奖励人数",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`,user_type, `platform`,country_code,app_version)
COMMENT "任务中心-签到数据"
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






 