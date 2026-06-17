


--    活跃用户 -------------
 with  act_user as (
select dt ,
user_type,
platform,
country_code,
app_version,
app_language,
user_id
 from 
(select  
a.dt ,
if(a.dt=to_date(a.reg_tm) ,1,2) as user_type ,
a.platform,
a.country_code,
a.app_version,
app_language,
a.user_id,
row_number()over(partition by a.user_id order by a.lst_tm desc ,a.platform,a.country_code,a.app_version,app_language) as rk_desc 
from 
dwm.dwm_user_wide_active_1d a 
where a.dt ='${date_var}'
and  a.event_name in  ('app_launch', 'app_start','interactive')
) v 
where  rk_desc =1 
)
,
--     获取用户媒体渠道值 -------------------


base_user as (

select
a.dt ,
a.user_type,
a.platform,
a.country_code,
a.app_version,
a.app_language,
a.user_id,
nvl(b.channel,'自然用户' ) channel 
from 
act_user a 
left join 
--   获取用户渠道信息 --------------
(select dt,user_id,channel from 
ads.ads_wide_user_channel_info_td
where dt ='${date_var}' ) b 
on 
a.user_id=b.user_id  and a.dt=b.dt 
) ,





-- ----------曝光点击 --------------------
show_click as 
(
 select  
a.event_name,
a.scene ,   
case  when   a.scene='bf_appopen_show' then '开屏'
      when   a.scene='bf_discover_window' then '首页弹窗'
      when   a.scene='bf_icon_tab' then '底部悬浮图'
      when   a.scene='tab' then '底部tab'
      when   a.scene='mylist_banner' then '追剧页面横幅'
      when   a.scene='profile_banner' then '我的页面横幅'
      when   a.scene='discover_carousel' then '顶部宣传图轮播'
      when   a.scene='feed_1' then 'Feed流首位'  ELSE a.scene end 
      as resource_name,
	  resource_bit_id, -- 资源位Id
	  user_id,
	  sum(show_click_cnt)  as show_click_cnt
from 
dwm.dwm_market_user_bf_act_entry_show_click_all_1d a 
where a.dt ='${date_var}'
group  by 1,2,3,4,5
)
,

-- ----------------------- 收入数据---------------------------
 user_amt as 
 (
select 
a.user_type,
a.platform,
a.country_code,
a.app_version,
a.app_language,
a.channel,
a.scene,a.resource_name,a.resource_bit_id ,
bitmap_agg( b.user_id) watch_short_unt,
sum(b.watch_short_cnt) watch_short_cnt,
bitmap_agg( c.eff_user) watch_eff_short_unt,-- 有效播放人数 >=5s 
sum(c.watch_times) watch_times,
bitmap_agg( d.user_id) iap_unt,
sum(d.iap_amt) as iap_amt ,
bitmap_agg( e.user_id) sub_unt,
sum(e.sub_amt) as sub_amt ,
bitmap_agg(coalesce( d.user_id,e.user_id)) pay_unt, --  付费人数
bitmap_agg( f.user_id) ad_unt,
sum(f.ad_amt) as ad_amt ,
COALESCE(sum(d.iap_amt), 0)  + COALESCE(sum(e.sub_amt), 0)  + COALESCE(sum(f.ad_amt),  0)  AS total_amt --  总收入
from 
(
select 
nvl(a.scene,'') as scene,
a.resource_name,
nvl(a.resource_bit_id , '') resource_bit_id,
a.user_id,
b.user_type,
b.platform,
b.country_code,
b.app_version,
b.app_language,
b.channel 
from 
show_click a 
inner join    -- ------------- 点击且活跃的用户 -----------------
base_user b 
on a.user_id=b.user_id 
where event_name='bf_act_entry_click_all'
 
) a 
left join 
--  剧观看人数 ,观看剧集
( 
 select user_id, 
	   count(distinct concat(short_play_code,episode)) as watch_short_cnt
	   from 
	  dwm.dwm_watch_user_reel_play_1d a 
	   where a.dt='${date_var}'  
group by 1
) b 
on a.user_id=b.user_id  
--  观看时长
left join (

 select user_id, 
	max(if(eff_watch_cnt>0,user_id,null)) as eff_user,
sum(watch_times) watch_times
	   from 
	  dwm.dwm_watch_user_play_time_real_1d a 
	   where a.dt='${date_var}'  
group by 1

)  c 
on a.user_id=c.user_id  
left join 
( select    -- 2）内购收入
      user_id,
      sum(pay_amt) as iap_amt
from dwm.dwm_trade_user_order_1d
 where dt = '${date_var}' and order_status in (2,5)
    group by 1
	) d 
	on a.user_id=d.user_id 
left join --  3) 订阅收入
( select  user_id,sum(pay_amt) as sub_amt
    from dwm.dwm_trade_user_subscribe_1d
 where dt = '${date_var}' and status in (1,2,5)
    group by 1 
	) e 
on a.user_id=e.user_id 
left join 
(
	 -- 4）广告收入
select  ad.user_id ,
 sum(nvl(ad.ecpm * fix.rate,ad.ecpm)) as ad_amt --  当日广告收入
 from (
 select   dt,user_id,ad_unit_id,country_code,ecpm from  dwm.dwm_ad_user_ad_revenue_1d  where dt = '${date_var}' and ecpm > 0   ) ad
 left join dim.dim_admob_amt_fix_rate_info fix
on  ad.dt = fix.dt and  nvl(ad.country_code,'') = nvl(fix.country_code,'') and nvl(ad.ad_unit_id,'') = nvl(fix.ad_unit,'') and fix.dt= '${date_var}'
group by  1
) f 
on a.user_id=f.user_id 
group by 1,2,3,4,5,6,7,8,9
) 



  --   汇总 
 insert overwrite table ads.`ads_bi_resource_base_data_1d`	 partition(dt='${date_var}')   
select  
a.user_type,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other'),
nvl(a.app_version,'other'),
nvl(a.app_language,'other'),
nvl(a.channel,'自然用户' ),
nvl(a.scene,'other'),
nvl(a.resource_name,'other'),
nvl(a.resource_bit_id ,'other'),
a.dau,
a.show_unt,
a.show_cnt,
a.click_unt,
a.click_cnt,
b.watch_short_unt,
b.watch_eff_short_unt,
b.watch_short_cnt,
b.watch_times,
b.iap_unt,
b.iap_amt ,
b.sub_unt,
b.sub_amt ,
b.ad_unt,
b.ad_amt ,
b.pay_unt,   -- 付费人数 
b.total_amt ,-- 总收入
 now() as etl_tm

from (
select
a.dt ,
a.user_type,
a.platform,
a.country_code,
a.app_version,
a.app_language,
a.channel ,
c.scene,c.resource_name,c.resource_bit_id ,
bitmap_agg( a.user_id) as dau ,
bitmap_agg( if(c.event_name='bf_act_entry_show_all',c.user_id,null)) show_unt,
sum(if(c.event_name='bf_act_entry_show_all',c.show_click_cnt,0)) show_cnt,
bitmap_agg( if(c.event_name='bf_act_entry_click_all',c.user_id,null)) click_unt,
sum(if(c.event_name='bf_act_entry_click_all',c.show_click_cnt,0)) click_cnt
from base_user a 
left join 
show_click c 
on a.user_id=c.user_id 
group by 1,2,3,4,5,6,7,8,9,10
) a 
left join 
user_amt b 
on 
nvl(a.scene,'')= nvl(b.scene,'') and nvl(a.resource_name,'') = nvl(b.resource_name ,'')  and nvl(a.resource_bit_id,'') =nvl(b.resource_bit_id,'')
 
 and  nvl(a.user_type,'')=nvl(b.user_type,'') and nvl(a.platform,'') =nvl(b.platform,'')   and nvl(a.country_code,'') =nvl(b.country_code,'')
and  nvl(a.app_version,'')=nvl(b.app_version,'') and nvl(a.app_language,'') =nvl(b.app_language,'')   and nvl(a.channel,'') =nvl(b.channel,'')




	/*
  hive建表语句

 
CREATE TABLE ads.`ads_bi_resource_base_data_1d` (
   user_type int comment '1：新用户,2:老用户',
  `platform` string  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
    `app_language` varchar(65533)  COMMENT "app语言",
	  `channel` varchar(65533)  COMMENT "媒体渠道",
  `scene` varchar(65533)  COMMENT "场景",
    `resource_name` varchar(65533)  COMMENT "资源位名称",
	  `resource_bit_id` varchar(65533)  COMMENT "资源位Id",	  
  dau binary comment 'dau',
  show_unt binary comment '曝光人数',
   show_cnt int comment '曝光次数',
   click_unt binary comment '点击人数',
   click_cnt int comment '点击次数',
      watch_short_unt binary comment '观看人数',  
	     watch_eff_short_unt binary comment '有效观看人数', 
   watch_short_cnt int comment '观看次数',
      watch_times bigint comment '观看时长', 
      iap_unt binary comment '内购人数',
   iap_amt decimal(20,6) comment '内购金额',
      sub_unt binary comment '订阅人数',
sub_amt  decimal(20,6) comment '订阅收入', 
ad_unt binary comment '广告人数',
ad_amt  decimal(20,10) comment '广告收入',
 pay_unt binary comment '付费人数',
total_amt  decimal(20,10) comment '总收入', 
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "资源位看板数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet





 sr建表


CREATE TABLE ads.`ads_bi_resource_base_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
   user_type int(11) comment '1：新用户,2:老用户',
  `platform` string  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
    `app_language` varchar(65533)  COMMENT "app语言",
	  `channel` varchar(65533)  COMMENT "媒体渠道",
  `scene` varchar(65533)  COMMENT "场景",
    `resource_name` varchar(65533)  COMMENT "资源位名称",
	  `resource_bit_id` varchar(65533)  COMMENT "资源位Id",	  
  dau bitmap comment 'dau',
  show_unt bitmap comment '曝光人数',
   show_cnt int(11) comment '曝光次数',
   click_unt bitmap comment '点击人数',
   click_cnt int(11) comment '点击次数',
      watch_short_unt bitmap comment '观看人数',  
	    watch_eff_short_unt bitmap comment '有效观看人数', 
   watch_short_cnt int(11) comment '观看次数',
      watch_times bigint(20) comment '观看时长', 
      iap_unt bitmap comment '内购人数',
   iap_amt decimal(20,6) comment '内购金额',
      sub_unt bitmap comment '订阅人数',
sub_amt  decimal(20,6) comment '订阅收入', 
ad_unt bitmap comment '广告人数',
ad_amt  decimal(20,10) comment '广告收入',
 pay_unt bitmap comment '付费人数',
total_amt  decimal(20,10) comment '总收入', 
  `etl_tm` datetime  COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`,user_type, `platform`,country_code,app_version,app_language,channel,scene,resource_name,resource_bit_id)
COMMENT "资源位看板数据"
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



/*  验证数据 

 
 select dt ,count(distinct dau) 活跃人数,
 count(distinct show_unt) 曝光人数,
 count(distinct click_unt) 点击人数,
 count(distinct watch_short_unt) 观看人数,
 count(distinct iap_unt) 内购人数,
 count(distinct sub_unt) 订阅人数,
 count(distinct ad_unt) 广告人数,
 count(distinct pay_unt) 付费人数
 from  ads.ads_bi_resource_base_data_1d
 group by 1 


select count(distinct user_id)
from 
dwm.dwm_user_wide_active_1d a 
where a.dt ='${date_var}'
and  a.event_name in  ('app_launch', 'app_start','interactive')





select event_name,count(distinct user_id)
from 
dwm.dwm_market_user_bf_act_entry_show_click_all_1d a 
where a.dt ='${date_var}'
and 
user_id in 
(select distinct user_id
from 
dwm.dwm_user_wide_active_1d a 
where a.dt ='${date_var}'
and  a.event_name in  ('app_launch', 'app_start','interactive')
) 
group by a.event_name 


select count(distinct user_id) from 
 dwm.dwm_watch_user_reel_play_1d 
 where dt ='${date_var}'
 and 
 user_id in 
 (select distinct user_id 
 from  
dwm.dwm_market_user_bf_act_entry_show_click_all_1d a 
where a.dt ='${date_var}' 
and event_name ='bf_act_entry_click_all')


select count(distinct user_id) from 
 dwm.dwm_trade_user_order_1d 
 where dt ='${date_var}' and  order_status in (2,5)
 and 
 user_id in 
 (select distinct user_id 
 from  
dwm.dwm_market_user_bf_act_entry_show_click_all_1d a 
where a.dt ='${date_var}' 
and event_name ='bf_act_entry_click_all')



select count(distinct user_id) from 
 dwm.dwm_trade_user_subscribe_1d 
 where dt ='${date_var}' and  status in (1,2,5)
 and 
 user_id in 
 (select distinct user_id 
 from  
dwm.dwm_market_user_bf_act_entry_show_click_all_1d a 
where a.dt ='${date_var}' 
and event_name ='bf_act_entry_click_all')




select count(distinct user_id) from 
 dwm.dwm_ad_user_ad_revenue_1d  
 where dt = '${date_var}' and ecpm > 0
 and 
 user_id in 
 (select distinct user_id 
 from  
dwm.dwm_market_user_bf_act_entry_show_click_all_1d a 
where a.dt ='${date_var}' 
and event_name ='bf_act_entry_click_all')



select count(distinct user_id) from (
select  user_id from 
 dwm.dwm_trade_user_order_1d 
 where dt ='${date_var}' and  order_status in (2,5)
 union all 
 select  user_id from 
 dwm.dwm_trade_user_subscribe_1d 
 where dt ='${date_var}' and  status in (1,2,5)
 ) a 
 where 
 user_id in 
 (select distinct user_id 
 from  
dwm.dwm_market_user_bf_act_entry_show_click_all_1d a 
where a.dt ='${date_var}' 
and event_name ='bf_act_entry_click_all')



 */
 
 
 


 