

--   dwm_ad_user_ad_revenue_1d 的用户有部分不在交互事件表里  ，这样会导致统计广告收入的时候会有部分缺失--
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
,

pay_date  as (

select 
tag.dt,tag.user_id ,
sum(if(pay.tp=1 ,pay.pay_amt,0)) as in_app_amt,
sum(if(pay.tp=2 ,pay.pay_amt,0)) as sub_amt,
sum(if(pay.tp=3 ,pay.pay_amt,0)) as ad_amt,
sum(pay.pay_amt) as total_amt,
bitmap_agg(if(pay.tp in (1,2) ,pay.user_id ,null )) as finish_check_pay_unt
from ( --  完成任务+签到的用户-- 
select dt, user_id from 
( 
select dt ,user_id   from dwm.dwm_inter_user_task_finish_1d 
where dt='${date_var}'  and task_name not in ('customize')
union all 
select dt ,user_id   from dwm.dwm_inter_user_check_in_click_1d
where dt='${date_var}'   
) a group by 1 ,2 
) tag
left join 
(  --   付费+广告数据
select cast(dt as string) as dt,user_id,1 as tp ,sum(pay_amt) pay_amt  from  
dwm.dwm_trade_user_order_1d
where dt ='${date_var}' and order_status in  (2,5)
group by 1 ,2 ,3
union all 
select dt ,user_id,2 as tp ,sum(pay_amt) pay_amt  from  
dwm.dwm_trade_user_subscribe_1d
where dt ='${date_var}' and status in (1,2,5) 
group by 1 ,2 ,3
union all 
select dt ,user_id,3 as tp ,sum(ecpm) ad_amt   from  
dwm.dwm_ad_user_ad_revenue_1d
where dt ='${date_var}'
group by 1 ,2 ,3
) pay 
on tag.dt=pay.dt and tag.user_id =pay.user_id 
group by 1,2 


) 
--  

 --      任务中心基础数据 -------------------
 --   汇总 
 insert overwrite table ads.`ads_bi_reward_task_base_data_not_push_1d`	 partition(dt='${date_var}')   

select

a.user_type,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other'),
nvl(a.app_version,'other'),
bitmap_agg( a.user_id) as dau ,
bitmap_agg( b.user_id) as page_click_unt,
sum(b.page_click_cnt) as  page_click_cnt,
bitmap_agg( c.user_id) as page_show_unt,
sum(c.page_show_cnt) as page_show_cnt,
bitmap_agg( d.user_id) as task_click_unt,
sum(d.task_click_cnt) as task_click_cnt,
bitmap_agg( e.user_id) as finish_unt,
sum(e.finish_cnt) as finish_cnt,
bitmap_agg( f.user_id) as finish_check_unt,

bitmap_union(f.finish_check_pay_unt) as finish_check_pay_unt,

sum(f.in_app_amt) in_app_amt, 
sum(f.sub_amt) sub_amt, 
sum(f.ad_amt) ad_amt,
sum(f.total_amt) total_amt,
bitmap_agg( g.user_id) as reward_fail_unt,
sum(g.reward_fail_cnt) as reward_fail_cnt,
now() as etl_tm
 from 
act_user a 

left join 
--  任务入口点击
(select dt ,user_id , sum(click_cnt) as page_click_cnt   from dwm.dwm_inter_user_reward_click_1d 
where dt='${date_var}'  group by 1 ,2 ) b 
on a.dt=b.dt and a.user_id =b.user_id 
left join 
-- 进入页面
(select dt ,user_id , sum(show_cnt) as page_show_cnt   from dwm.dwm_inter_user_reward_show_1d 
where dt='${date_var}' group by 1 ,2) c 
on a.dt=c.dt and a.user_id =c.user_id 
left join 
-- 任务点击
(select dt ,user_id , sum(click_cnt) as task_click_cnt   from dwm.dwm_inter_user_task_click_1d 
where dt='${date_var}'  and task_name not in ('customize') group by 1 ,2) d 
on a.dt=d.dt and a.user_id =d.user_id 
left join 
-- 任务完成 
(select dt ,user_id , sum(click_cnt) as finish_cnt   from dwm.dwm_inter_user_task_finish_1d 
where dt='${date_var}'  and task_name not in ('customize') group by 1 ,2) e 
on a.dt=e.dt and a.user_id =e.user_id 
left join 
--  收入
(select dt ,user_id, in_app_amt, sub_amt, ad_amt,total_amt,finish_check_pay_unt from  pay_date a ) f
on  a.dt=f.dt and a.user_id =f.user_id 
left join 
-- 任务奖励下发失败
(select dt ,user_id , sum(reward_fail_cnt) as reward_fail_cnt   from dwm.dwm_inter_user_task_finish_reward_fail_1d 
where dt='${date_var}' and task_name not in ('customize')  group by 1 ,2) g 
on a.dt=g.dt and a.user_id =g.user_id 

group by 1,2,3,4
;


 
 

		
		
		/*

  hive建表语句



CREATE TABLE ads.`ads_bi_reward_task_base_data_not_push_1d` (
user_type int comment '1：新用户,2:老用户',
  `platform` string  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  dau binary comment 'dau',
  page_click_unt binary comment '任务入口点击人数',
   page_click_cnt int comment '任务入口点击次数',
   page_show_unt binary comment '进入任务页面人数',
   page_show_cnt int comment '进入任务页面次数',
      task_click_unt binary comment '任务点击人数',
   task_click_cnt int comment '任务点击次数',
      finish_unt binary comment '完成任务人数',
   finish_cnt int comment '完成任务次数',
      finish_check_unt binary comment '完成任务+签到人数',
	  finish_check_pay_unt  binary comment '完成任务+签到人数中的付费人数',
 in_app_amt  decimal(20,6) comment '内购收入', 
sub_amt  decimal(20,6) comment '订阅收入', 
ad_amt  decimal(20,10) comment '广告收入', 
total_amt  decimal(20,10) comment '总收入', 
  reward_fail_unt binary comment '任务奖励下发失败人数',  
   reward_fail_cnt int comment '任务奖励下发失败次数',
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "任务中心-基础数据，不包含推送数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet



 sr建表


CREATE TABLE ads.`ads_bi_reward_task_base_data_not_push_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  user_type int(11) comment '1：新用户,2:老用户',
  `platform`  varchar(65533)   COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
 dau bitmap comment 'dau',
  page_click_unt bitmap comment '任务入口点击人数',
   page_click_cnt int(11) comment '任务入口点击次数',
   page_show_unt bitmap comment '进入任务页面人数',
   page_show_cnt int(11) comment '进入任务页面次数',
      task_click_unt bitmap comment '任务点击人数',
   task_click_cnt int(11) comment '任务点击次数',
      finish_unt bitmap comment '完成任务人数',
   finish_cnt int(11) comment '完成任务次数',
      finish_check_unt bitmap comment '完成任务+签到人数',
	    finish_check_pay_unt  bitmap comment '完成任务+签到人数中的付费人数',
 in_app_amt  decimal(20,6) comment '内购收入', 
sub_amt  decimal(20,6) comment '订阅收入', 
ad_amt  decimal(20,10) comment '广告收入', 
total_amt  decimal(20,10) comment '总收入', 
  reward_fail_unt bitmap comment '任务奖励下发失败人数',  
   reward_fail_cnt int(11) comment '任务奖励下发失败次数',
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`,user_type, `platform`,country_code,app_version)
COMMENT "任务中心-基础数据，不包含推送数据"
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



/* 验证数据 




select dt,count(distinct dau),count(distinct page_click_unt),sum(page_click_cnt),
count(distinct page_show_unt),sum(page_show_cnt),
count(distinct task_click_unt),sum(task_click_cnt),
count(distinct finish_unt),sum(finish_cnt),
count(distinct finish_check_unt),sum(in_app_amt),sum(sub_amt),sum(ad_amt),sum(total_amt),
count(reward_fail_unt),sum(reward_fail_cnt)
from   ads.`ads_bi_reward_task_base_data_not_push_1d`	 
 group by 1 


select count(distinct user_id ),sum(click_cnt) from dwm.dwm_inter_user_reward_click_1d 
where dt='${date_var}'
and user_id in 
(select  
a.user_id
from 
dwm.dwm_user_wide_active_1d a 
where a.dt ='${date_var}'
and  a.event_name in  ('app_launch', 'app_start','interactive')
group by 1 )




select count(distinct user_id ),sum(show_cnt) from dwm.dwm_inter_user_reward_show_1d 
where dt='${date_var}'
and user_id in 
(select  
a.user_id
from 
dwm.dwm_user_wide_active_1d a 
where a.dt ='${date_var}'
and  a.event_name in  ('app_launch', 'app_start','interactive')
group by 1 )




select count(distinct user_id ),sum(click_cnt) from dwm.dwm_inter_user_task_click_1d 
where dt='${date_var}'
and user_id in 
(select  
a.user_id
from 
dwm.dwm_user_wide_active_1d a 
where a.dt ='${date_var}'
and  a.event_name in  ('app_launch', 'app_start','interactive')
group by 1 )




select count(distinct user_id ),sum(click_cnt) from dwm.dwm_inter_user_task_finish_1d 
where dt='${date_var}'
and user_id in 
(select  
a.user_id
from 
dwm.dwm_user_wide_active_1d a 
where a.dt ='${date_var}'
and  a.event_name in  ('app_launch', 'app_start','interactive')
group by 1 )



*/
