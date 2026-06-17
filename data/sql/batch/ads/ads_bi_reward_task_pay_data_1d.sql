 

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


base_data as (

select a.user_type,a.platform,a.country_code,a.app_version, a.user_id ,b.event_name from 
act_user a 
inner join 
(
select dt,user_id,'task_click'as event_name from  dwm.dwm_inter_user_task_click_1d  where dt ='${date_var}'
union all 
select dt,user_id,'task_finish'as event_name from  dwm.dwm_inter_user_task_finish_1d  where dt ='${date_var}'
union all 
select dt,user_id,'reward_show'as event_name from  dwm.dwm_inter_user_reward_show_1d  where dt ='${date_var}'
 
) b 
on a.dt=b.dt   and a.user_id=b.user_id 

)
 
insert overwrite ads.ads_bi_reward_task_pay_data_1d partition(dt ='${date_var}')
select a.user_type,a.platform,a.country_code,a.app_version, a.event_name,
bitmap_agg(a.user_id) as task_unt,
bitmap_agg(b.user_id) as pay_unt,
bitmap_agg(if(b.tp=2,b.user_id,null)) as sub_unt,
bitmap_agg(if(b.tp=1,b.user_id,null)) as inapp_unt,
sum(b.pay_amt) as pay_amt,
sum(if(b.tp=2,b.pay_amt,0)) as sub_amt,
sum(if(b.tp=1,b.pay_amt,0)) as inapp_amt,
now() as etl_tm
from 
base_data a 
left join 
( select dt,user_id,1 as tp, sum(pay_amt) pay_amt from dwm.dwm_trade_user_order_1d
where dt='${date_var}' and order_status in (2,5)
group by 1,2,3
union all 
select dt,user_id,2 as tp, sum(pay_amt) pay_amt from dwm.dwm_trade_user_subscribe_1d
where dt='${date_var}' and status in (1,2,5)
group by 1,2,3 ) b 
 on a.user_id=b.user_id
 group by 1,2,3,4,5







/*
CREATE TABLE ads.ads_bi_reward_task_pay_data_1d(
  user_type int comment '1：新用户，2：老用户',
  `platform` string COMMENT '平台 1 安卓 2iOS ',
  `country_code` string COMMENT '投放国家',
  `app_version` string COMMENT 'app版本',
  event_name string COMMENT '事件',
  task_unt   binary comment' 任务人数		',
  pay_unt binary comment' 付费人数	    ',
 sub_unt binary comment' 订阅人数	    ',
 inapp_unt binary comment' 内购人数	    ',
 pay_amt decimal(20,6) comment' 总付费金额	    ',
 sub_amt decimal(20,6) comment' 订阅金额	    ',
  inapp_amt decimal(20,6) comment' 内购金额	    ',
  etl_tm string comment'清洗时间'
 )
  COMMENT "任务中心-用户付费数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
  




CREATE TABLE ads.`ads_bi_reward_task_pay_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  user_type int(11) comment '1：新用户,2:老用户',
  `platform`  varchar(65533)   COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
    event_name string COMMENT '事件',
    task_unt   bitmap comment' 总点击看剧人数		',
pay_unt bitmap comment' 付费人数	    ',
 sub_unt bitmap comment' 订阅人数	    ',
 inapp_unt bitmap comment' 内购人数	    ',
 pay_amt decimal(20,6) comment' 总付费金额	    ',
 sub_amt decimal(20,6) comment' 订阅金额	    ',
  inapp_amt decimal(20,6) comment' 内购金额	    ',
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`,user_type, `platform`,country_code,app_version,event_name)
COMMENT "任务中心-用户付费数据"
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