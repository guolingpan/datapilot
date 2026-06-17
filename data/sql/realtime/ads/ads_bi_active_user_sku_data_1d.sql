


 insert overwrite ads.ads_bi_active_user_sku_data_1d partition(dt='${date_var}')
--    活跃用户 -------------
 with  act_user as (
select dt ,
is_new_user,
platform,
country_code,
app_version,
app_language,
reg_days,
user_id
 from 
(select  
a.dt ,
if(a.dt=date(a.reg_tm) ,1,2) as is_new_user , -- 1：新用户  2:非新用户
a.platform,
a.country_code,
a.app_version,
app_language,
a.user_id,
reg_days,
row_number()over(partition by a.user_id order by a.lst_tm desc,a.platform,a.country_code,a.app_version,app_language ) as rk_desc 
from 
dwm.dwm_user_wide_active_1d a 
where a.dt ='${date_var}'
and  a.event_name in  ('app_launch', 'app_start','interactive')
) v 
where  rk_desc =1 
),


pay_data as 
(  -- 内购
select user_id,1 as tp  from dwm.dwm_trade_user_order_1d
where dt<='${date_var}' and order_status in (2,5) group by  1
union all  -- 订阅
select user_id,2 as tp  from dwm.dwm_trade_user_subscribe_1d
where dt<='${date_var}' and status in (1,2,5) group by 1 
)

select 
a.dt ,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
ifnull(a.country_code,'other'),
ifnull(a.app_version,'other'),
ifnull(a.app_language,'other'),
case when a.reg_days=0 then 1 
when a.reg_days=1 then 2
when a.reg_days=2 then 3 
when a.reg_days=3 then 4 
when a.reg_days>=4 and a.reg_days<=7  then 5
when a.reg_days>=8 and a.reg_days<=15 then 6 
when a.reg_days>=16 and a.reg_days<=30 then 7 
when a.reg_days>=31 and a.reg_days<=60 then 8 
when a.reg_days>=61 and a.reg_days<=90 then 9 
when a.reg_days>=91 and a.reg_days<=120 then 10 
when a.reg_days>=121 and a.reg_days<=150 then 11 
when a.reg_days>=151 and a.reg_days<=180 then 12
when a.reg_days>=181  then 13
end as  user_type,
is_new_user,
if(d.user_id is not null ,1 ,0) as is_sub_status , -- 1：是在期会员  0：非在期会员
ifnull(e.sku_id,'other') as sku_id ,
ifnull(e.sku_name,'other') as sku_name ,

bitmap_agg( a.user_id) as dau ,
bitmap_agg( if(b.tp=2,b.user_id,null)) as sub_user, --  历史有订阅用户
bitmap_agg( if(b.tp=1,b.user_id,null)) as iap_user, --  历史有内购用户
bitmap_agg( if(pay.user_id is not null ,pay.user_id,null)) as iap_sub_user, -- 历史有内购且订阅的用户
bitmap_agg( b.user_id) as pay_user,                 --  历史有付费用户
bitmap_agg( if (b.user_id is null and c.user_id is not null , c.user_id ,null)) as ad_user,  -- 历史无付费且当日有广告行为用户
bitmap_agg( if (b.user_id is null and c.user_id is  null , a.user_id ,null)) as inactive_user, -- 历史无付费且当日无广告行为用户
bitmap_agg(e.user_id) as pay_unt ,
sum(e.pay_amt) as pay_amt ,
sum(e.pay_cnt) as pay_cnt ,
now() as etl_tm 
from act_user  a 
left join 
pay_data b 
on a.user_id=b.user_id 

left join 
(
select user_id,count(1) from pay_data group by 1 having count(1)>1
) pay 
on a.user_id =pay.user_id 

left join 
  -- 广告
( select user_id,count(1) from dwm.dwm_ad_user_ad_real_impressions_1d
where dt='${date_var}'  group by 1 ) c 
 on a.user_id=c.user_id 
 -- 判断是否在期会员
 left join 
 (select dt ,user_id from  dwm.dwm_trade_user_online_subscribe_1d where dt='${date_var}'  group by 1,2 ) d 
  on a.user_id=d.user_id  and a.dt=d.dt

left join 
( --      计算内购、订阅 sku 收入 --------------------
select a.dt,a.sku_id,b.gp_sku_id as sku_name,a.user_id,sum(a.pay_amt) as pay_amt ,sum(pay_cnt) as pay_cnt
from  dwm.dwm_trade_user_order_1d a  
left join 
dim.dim_inapp_sku_product_view b 
on a.sku_id=b.product_id 
where a.dt='${date_var}' and a.order_status in (2,5)
group by 1,2,3,4
union all  -- 订阅
select  a.dt,a.product_id as sku_id,b.sku_id as sku_name,a.user_id,sum(pay_amt) pay_amt,sum(pay_cnt) as pay_cnt
  from dwm.dwm_trade_user_subscribe_1d  a 
left join dim.dim_sub_product_info_view b 
on a.product_id=b.product_id 
where a.dt='${date_var}' and a.status in (1,2,5) 
group by 1,2,3,4
 ) e 
 on a.dt=e.dt and a.user_id=e.user_id 
  
group by 1,2,3,4,5,6,7,8,9,10











/*



CREATE TABLE ads.ads_bi_active_user_sku_date_1d (
  `dt` date NOT NULL COMMENT "日期",
  `platform` varchar(255) NOT NULL COMMENT "平台 1-安卓 2-ios",
  `country_code` varchar(65533) NOT NULL COMMENT "投放国家",
  `app_version` varchar(65533) NOT NULL COMMENT "版本号",
  `app_language` varchar(65533) NOT NULL COMMENT "app-语言",
  `user_type` int(11) NOT NULL COMMENT "用户类型",
  is_new_user  int(11) NOT NULL COMMENT "1：新用户  2:非新用户",
  `is_sub_status` int(11) NOT NULL COMMENT "1:在期会员 0：非在期",
  
sku_id varchar(255) NOT NULL COMMENT "sku_id ",
sku_name varchar(65533) NOT NULL COMMENT "sku名称 ",
  
  `dau` bitmap NULL COMMENT "日活（交活）",
  `sub_user` bitmap NULL COMMENT "历史有订阅用户",
  `iap_user` bitmap NULL COMMENT "历史有内购用户",
  `pay_user` bitmap NULL COMMENT "历史有付费用户",
  `ad_user` bitmap NULL COMMENT "历史无付费且当日有广告行为用户",
  `inactive_user` bitmap NULL COMMENT "历史无付费且当日无广告行为用户",
  pay_unt bitmap NULL COMMENT "付费人数",
  pay_amt decimal(20,6) comment '付费金额',
 pay_cnt int(11) comment'付费订单数',
  
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
PRIMARY KEY(`dt`, `platform`, `country_code`, `app_version`, `app_language`, `user_type`,is_new_user, `is_sub_status`,sku_id,sku_name)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`platform`, `country_code`) BUCKETS 3 
PROPERTIES (
"compression" = "LZ4",
"enable_persistent_index" = "true",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);

*/