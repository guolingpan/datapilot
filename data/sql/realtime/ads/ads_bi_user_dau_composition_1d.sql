

insert overwrite ads.ads_bi_user_dau_composition_1d partition(dt='${date_var}')
with 
pay_data as 
( 
select user_id,max(iap_tp) iap_tp,max(sub_tp) sub_tp from (
 -- 内购
select user_id,1 as iap_tp,0 as sub_tp  from dwm.dwm_trade_user_order_1d
where dt<='${date_var}' and order_status in (2,5) group by  1
union all  -- 订阅
select user_id,0 as iap_tp,1 as sub_tp  from dwm.dwm_trade_user_subscribe_1d
where dt<='${date_var}' and status in (1,2,5) group by 1 
)  a group by 1 
)

-- select * from (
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
--  新增字段
a.reg_days,

if(d.user_id is not null ,1 ,0) as is_sub_status , -- 1：是在期会员  0：非在期会员
bitmap_agg( a.user_id) as dau ,
bitmap_agg( if( b.iap_tp=0 and b.sub_tp=1,b.user_id ,null)) as sub_user,-- 历史仅订阅的用户
bitmap_agg( if( b.iap_tp=1 and b.sub_tp=0,b.user_id ,null))  as iap_user,--   历史仅内购的用户
bitmap_agg( if(b.iap_tp=1 and b.sub_tp=1,b.user_id ,null)) as iap_sub_user, -- 历史有内购且订阅的用户

bitmap_agg( b.user_id) as pay_user,                 --  历史有付费用户
bitmap_agg( if (b.user_id is null and c.user_id is not null , c.user_id ,null)) as ad_user,  -- 历史无付费且当日有广告行为用户
bitmap_agg( if (b.user_id is null and c.user_id is  null , a.user_id ,null)) as inactive_user, -- 历史无付费且当日无广告行为用户
now() as etl_tm 
from dwm.dwm_user_wide_active_1d  a 
left join 
pay_data b 
on a.user_id=b.user_id 
left join 
  -- 广告
( select user_id,count(1) from dwm.dwm_ad_user_ad_real_impressions_1d
where dt='${date_var}'  group by 1 ) c 
 on a.user_id=c.user_id 
 -- 判断是否在期会员
 left join 
 (select dt ,user_id from  dwm.dwm_trade_user_online_subscribe_1d where dt='${date_var}'  group by 1,2 ) d 
  on a.user_id=d.user_id  and a.dt=d.dt 
 
where a.dt='${date_var}' and a.event_name in ('app_launch','app_start','interactive')
group by 1,2,3,4,5,6,7,8
-- ) v where platform is null  

















/*----------------旧版本---------------






insert overwrite ads.ads_bi_user_dau_composition_1d partition(dt='${date_var}')


with 
pay_data as 
(  -- 内购
select user_id,1 as tp  from dwm.dwm_trade_user_order_1d
where dt<='${date_var}' and order_status in (2,5) group by  1
union all  -- 订阅
select user_id,2 as tp  from dwm.dwm_trade_user_subscribe_1d
where dt<='${date_var}' and status in (1,2,5) group by 1 
)

-- select * from (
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
if(d.user_id is not null ,1 ,0) as is_sub_status , -- 1：是在期会员  0：非在期会员
bitmap_agg( a.user_id) as dau ,
bitmap_agg( if(b.tp=2,b.user_id,null)) as sub_user, --  历史有订阅用户
bitmap_agg( if(b.tp=1,b.user_id,null)) as iap_user, --  历史有内购用户
bitmap_agg( if(pay.user_id is not null ,pay.user_id,null)) as iap_sub_user, -- 历史有内购且订阅的用户

bitmap_agg( b.user_id) as pay_user,                 --  历史有付费用户
bitmap_agg( if (b.user_id is null and c.user_id is not null , c.user_id ,null)) as ad_user,  -- 历史无付费且当日有广告行为用户
bitmap_agg( if (b.user_id is null and c.user_id is  null , a.user_id ,null)) as inactive_user, -- 历史无付费且当日无广告行为用户
now() as etl_tm 
from dwm.dwm_user_wide_active_1d  a 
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
 
where a.dt='${date_var}' and a.event_name in ('app_launch','app_start','interactive')
group by 1,2,3,4,5,6,7
-- ) v where platform is null 
 
 
 */
 
 /*建表语句
          
		  

CREATE TABLE ads.`ads_bi_user_dau_composition_1d` (
  `dt` date NOT NULL COMMENT "日期",
    `platform` varchar(255) not NULL COMMENT "平台 1-安卓 2-ios",
  `country_code` varchar(65533) not NULL COMMENT "投放国家",
  `app_version` varchar(65533) not NULL COMMENT "版本号",
  `app_language` varchar(65533) not NULL COMMENT "app-语言",
  user_type  int(11) not null comment '用户类型',
    `dau` bitmap NULL COMMENT "日活（交活）",
	
	    `sub_user` bitmap NULL COMMENT "历史有订阅用户",
		
		    `iap_user` bitmap NULL COMMENT "历史有内购用户",
			
			    `pay_user` bitmap NULL COMMENT "历史有付费用户",
				
				    `ad_user` bitmap NULL COMMENT "历史无付费且当日有广告行为用户",
     `inactive_user` bitmap NULL COMMENT "历史无付费且当日无广告行为用户",
  etl_tm datetime comment '清洗时间'
 
) ENGINE=OLAP 
PRIMARY KEY(`dt`, `platform`, `country_code`,app_version,app_language,user_type)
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