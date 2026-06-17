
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
row_number()over(partition by a.user_id order by a.lst_tm desc,a.platform,a.country_code,a.app_version,app_language ) as rk_desc 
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




-- =================10月10号之前用 reel_show ================
/*
-- 曝光
show_user as  
(
select dt,user_id,
get_json_object(event_extra,'$.module_name')  as  module_name,
count(distinct event_id) as show_cnt
from dwd.dwd_flow_app_event_all_user
where dt='${date_var}' and event_name ='reel_show' and u_device_id is not null
group by 1,2,3
) 
,
*/

-- 修正方式：10.10号之后用  discover_module_show 埋点 ,10月10号开始重跑数据

-- 曝光
show_user as  
(
select to_date(event_time) as dt ,user_id,
get_json_object(event_extra,'$.module_name')  as  module_name,
count(distinct event_id) as show_cnt
from dwd.dwd_flow_app_event_all_user
where dt='${date_var}' and
to_date(event_time)='${date_var}' and 
event_name ='discover_module_show' and u_device_id is not null
group by 1,2,3
) 
,


-- ----------------------曝光后的用户行为数据 ------------------
show_data as (
select 
a.module_name,
a.user_type,
a.platform,
a.country_code,
a.app_version,
a.app_language,
a.channel,
bitmap_agg( b.user_id) watch_short_unt,
sum(b.watch_cnt) watch_short_cnt,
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
select  -- -------------------曝光且活跃的用户 ------------------------
nvl(a.module_name,'') module_name ,
a.user_id,
b.user_type,
b.platform,
b.country_code,
b.app_version,
b.app_language,
b.channel 
from 
show_user a 
inner join 
base_user b 
on a.user_id=b.user_id 
) a 
left join 
--  剧观看人数 ,观看次数
( 
select user_id,nvl(module_name,'') module_name ,sum( watch_cnt)  watch_cnt
from 
 dwm.dwm_watch_user_reel_play_1d 
 where dt ='${date_var}'
 group by 1 ,2
) b 
on a.user_id=b.user_id and a.module_name =b.module_name 
--  观看时长
left join (
select user_id,nvl(module_name,'') module_name ,
max(if(eff_watch_cnt>0,user_id,null)) as eff_user,
sum(watch_times) watch_times
from dwm.dwm_watch_user_play_time_real_1d 
 where dt ='${date_var}'
 group by 1,2
)  c 
on a.user_id=c.user_id and a.module_name =c.module_name 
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
group by 1,2,3,4,5,6,7
)


  --   汇总 
 insert overwrite table ads.`ads_bi_show_module_data_1d_mid`	 partition(dt='${date_var}') 
select  
a.user_type,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other'),
nvl(a.app_version,'other'),
nvl(a.app_language,'other'),
nvl(a.channel,'自然用户' ),
nvl(a.module_name,'other'),
a.dau,
a.show_unt,
a.show_cnt,
b.watch_short_unt,
b.watch_short_cnt,
b.watch_eff_short_unt,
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
from 
(
select 
a.user_type,
a.platform,
a.country_code,
a.app_version,
a.app_language,
a.channel,
c.module_name,
bitmap_agg(a.user_id ) as dau,
bitmap_agg(c.user_id )as show_unt,
sum(c.show_cnt)   as show_cnt
from 
base_user a 
left join 
show_user c  
on  a.user_id=c.user_id
group by 1,2,3,4,5,6,7
) a 
left join 
show_data b 
on  nvl(a.module_name,'')=nvl(b.module_name,'')
and  nvl(a.user_type,'')=nvl(b.user_type,'') and nvl(a.platform,'') =nvl(b.platform,'')   and nvl(a.country_code,'') =nvl(b.country_code,'')
and  nvl(a.app_version,'')=nvl(b.app_version,'') and nvl(a.app_language,'') =nvl(b.app_language,'')   and nvl(a.channel,'') =nvl(b.channel,'')




/*
建表语句
CREATE TABLE ads.`ads_bi_show_module_data_1d_mid` (
   user_type int comment '1：新用户,2:老用户',
  `platform` string  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
    `app_language` varchar(65533)  COMMENT "app语言",
	  `channel` varchar(65533)  COMMENT "媒体渠道",
  `module_name` varchar(65533)  COMMENT "模块名称",  
  dau binary comment 'dau',
  show_unt binary comment '曝光人数',
   show_cnt int comment '曝光次数',
      watch_short_unt binary comment '观看人数',  
   watch_short_cnt int comment '观看次数',
      watch_eff_short_unt binary comment '观看人数', 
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
COMMENT "reel_show曝光模块行为数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet


*/




