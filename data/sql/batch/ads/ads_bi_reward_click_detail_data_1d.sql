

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

 

 --      任务中心基础数据 -------------------
 --   汇总 
 insert overwrite table ads.`ads_bi_reward_click_detail_data_1d`	 partition(dt='${date_var}')   

select
a.user_type,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other'),
nvl(a.app_version,'other'),
bitmap_agg( a.user_id) as dau ,

    bitmap_agg( b.user_id ) AS  page_click_unt,
    bitmap_agg( CASE WHEN b.scene = 'unlock_button_popup' THEN b.user_id END) AS unlock_click_unt,
    bitmap_agg( CASE WHEN b.scene = 'push' THEN b.user_id END) AS push_click_unt,
    bitmap_agg( CASE WHEN b.scene = 'profile_reward' THEN b.user_id END) AS profile_reward_click_unt,
    bitmap_agg( CASE WHEN b.scene = 'discover' THEN b.user_id END) AS discover_click_unt,
    bitmap_agg( CASE WHEN b.scene = 'ads_coins' THEN b.user_id END) AS ads_coins_click_unt,
    bitmap_agg( CASE WHEN b.scene = 'immersion_reward' THEN b.user_id END) AS immersion_reward_click_unt,
    bitmap_agg( CASE WHEN b.scene = 'shorts' THEN b.user_id END) AS shorts_click_unt,
    bitmap_agg( CASE WHEN b.scene = 'real_time_activity' THEN b.user_id END) AS activity_click_unt,
	   -- 点击PV各个维度
    sum(b.page_click_cnt) AS page_click_cnt,
    sum(CASE WHEN  b.scene  = 'unlock_button_popup' THEN b.page_click_cnt END) AS unlock_click_cnt,
    sum(CASE WHEN  b.scene  = 'push' THEN b.page_click_cnt END) AS push_click_cnt,
    sum(CASE WHEN  b.scene  = 'profile_reward' THEN b.page_click_cnt END) AS profile_reward_click_cnt,
    sum(CASE WHEN  b.scene  = 'discover' THEN b.page_click_cnt END) AS discover_click_cnt,
    sum(CASE WHEN  b.scene  = 'ads_coins' THEN b.page_click_cnt END) AS ads_coins_click_cnt,
    sum(CASE WHEN  b.scene  = 'immersion_reward' THEN b.page_click_cnt END) AS immersion_reward_click_cnt,
    sum(CASE WHEN  b.scene  = 'shorts' THEN b.page_click_cnt END) AS shorts_click_cnt,
    sum(CASE WHEN  b.scene  = 'real_time_activity' THEN b.page_click_cnt END) AS activity_click_cnt ,
now() as etl_tm
 from 
act_user a 

left join 
--  任务入口点击
(select dt ,user_id ,scene,  sum(click_cnt) as page_click_cnt   from dwm.dwm_inter_user_reward_click_1d 
where dt='${date_var}' group by 1 ,2,3 ) b 
on a.dt=b.dt and a.user_id =b.user_id 
 

group by 1,2,3,4
;
 
 
 
 
 
 
 
 
 
 
 


		
		
		/*

  hive建表语句



CREATE TABLE ads.ads_bi_reward_click_detail_data_1d (
  user_type int comment '1：新用户,2:老用户',
  `platform` string  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  dau binary comment 'dau',
  page_click_unt binary comment '任务入口点击人数',
  unlock_click_unt binary comment "点击UV_带解锁页面",
  push_click_unt binary comment   "点击UV_点击推送",
 profile_reward_click_unt binary comment "点击UV_我的页面奖励",
 discover_click_unt binary comment    "点击UV_首页",
 ads_coins_click_unt binary comment    "点击UV_剧集解锁沉浸页的待解锁弹窗",
immersion_reward_click_unt binary comment    "点击UV_沉浸页右上角",
 shorts_click_unt binary comment  "点击UV_feed流",
 activity_click_unt binary comment "点击UV_实时活动",
 page_click_cnt int comment '任务入口点击次数',
 unlock_click_cnt int comment "点击PV_带解锁页面",
 push_click_cnt int comment  "点击PV_点击推送",
 profile_reward_click_cnt int comment "点击PV_我的页面奖励",
 discover_click_cnt int comment "点击PV_首页",
ads_coins_click_cnt  int comment "点击PV_剧集解锁沉浸页的待解锁弹窗",
 immersion_reward_click_cnt int comment "点击PV_沉浸页右上角",
 shorts_click_cnt int comment "点击PV_feed流",
activity_click_cnt  int comment "点击PV_实时活动" ,
 
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "任务中心-点击详情数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet



 sr建表


CREATE TABLE ads.`ads_bi_reward_click_detail_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  user_type int(11) comment '1：新用户,2:老用户',
  `platform`  varchar(65533)   COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
 dau bitmap comment 'dau',
  page_click_unt bitmap comment '任务入口点击人数',
    unlock_click_unt bitmap comment "点击UV_带解锁页面",
  push_click_unt bitmap comment   "点击UV_点击推送",
 profile_reward_click_unt bitmap comment "点击UV_我的页面奖励",
 discover_click_unt bitmap comment    "点击UV_首页",
 ads_coins_click_unt bitmap comment    "点击UV_剧集解锁沉浸页的待解锁弹窗",
immersion_reward_click_unt bitmap comment    "点击UV_沉浸页右上角",
 shorts_click_unt bitmap comment  "点击UV_feed流",
 activity_click_unt bitmap comment "点击UV_实时活动",
 page_click_cnt int(11) comment '任务入口点击次数',
 unlock_click_cnt int(11) comment "点击PV_带解锁页面",
 push_click_cnt int(11) comment  "点击PV_点击推送",
 profile_reward_click_cnt int(11) comment "点击PV_我的页面奖励",
 discover_click_cnt int(11) comment "点击PV_首页",
ads_coins_click_cnt  int(11) comment "点击PV_剧集解锁沉浸页的待解锁弹窗",
 immersion_reward_click_cnt int(11) comment "点击PV_沉浸页右上角",
 shorts_click_cnt int(11) comment "点击PV_feed流",
activity_click_cnt  int(11) comment "点击PV_实时活动" ,
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`,user_type, `platform`,country_code,app_version)
COMMENT "任务中心-点击详情数据"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`platform`,country_code) BUCKETS 1 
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
from   ads.`ads_bi_reward_task_base_data_1d_new`	 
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
