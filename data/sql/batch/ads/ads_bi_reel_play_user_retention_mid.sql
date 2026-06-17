

 with active as  (
 select dt,user_id 
from dwm.dwm_user_wide_active_1d a 
where dt>=date_add('${date_var}',-30) and dt <='${date_var}'  and dt >='2025-04-19' and  a.event_name in  ('app_launch', 'app_start','interactive')
group by 1,2 
 ) 
 
--  留存数据-----------------
 insert overwrite table ads.ads_bi_reel_play_user_retention_mid partition(dt)
 
select 
a.user_type,
case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
nvl(a.country_code,'other') country_code,
nvl(a.app_version,'other') app_version,
nvl(a.app_language,'other')app_language,
nvl(a.channel,'自然用户' ) channel,
nvl(a.module_name,'other') as module_name,
nvl(a.scene,'other') as scene,
nvl(a.page_from,'other') as page_from,
bitmap_agg(if(b.dt=date_add(a.dt,1),b.user_id ,null )) as reten_unt_1d,
bitmap_agg( if(b.dt=date_add(a.dt,7),b.user_id ,null )) as reten_unt_7d,
bitmap_agg( if(b.dt=date_add(a.dt,15),b.user_id ,null )) as reten_unt_15d,
bitmap_agg( if(b.dt=date_add(a.dt,30),b.user_id ,null )) as reten_unt_30d,
a.dt
from (
select
a.dt,
a.module_name,
a.scene,
a.page_from,
a.user_id,
a.platform,
a.country_code,
a.app_version,
a.app_language,
if(a.dt=to_date(a.reg_tm) ,1,2) as user_type ,
b.channel 
from dwm.dwm_watch_user_reel_play_1d a 
inner join active ac  --   播放且活跃的 -------------
on a.dt=ac.dt and a.user_id=ac.user_id 
left join 
--   获取用户渠道信息 --------------
(select dt,user_id,channel from 
ads.ads_wide_user_channel_info_td
where dt>=date_add('${date_var}',-30) and dt <='${date_var}'   and dt >='2025-04-19') b 
on a.user_id=b.user_id  and a.dt=b.dt 
 where a.dt>=date_add('${date_var}',-30) and a.dt <='${date_var}'
 group by  1 ,2,3,4,5,6,7,8,9,10,11
)  a 
left join 
active b 
on a.user_id =b.user_id 
and b.dt>=a.dt  and b.dt<=date_add(a.dt,30)
group by 1,2,3,4,5,6,7,8,9,14





/*


count(distinct if(b.dt=date_add(a.dt,1),b.user_id ,null )) as reten_unt_1d,
count(distinct if(b.dt=date_add(a.dt,7),b.user_id ,null )) as reten_unt_7d,
count(distinct if(b.dt=date_add(a.dt,15),b.user_id ,null )) as reten_unt_15d,
count(distinct if(b.dt=date_add(a.dt,30),b.user_id ,null )) as reten_unt_30d,



select dt ,user_type,country_code,app_version,app_language,channel,module_name,
bitmap_count(bitmap_union(reten_unt_1d) as  reten_unt_1d,
bitmap_count(bitmap_union(reten_unt_7d) as  reten_unt_7d,
bitmap_count(bitmap_union(reten_unt_15d) as  reten_unt_15d,
bitmap_count(bitmap_union(reten_unt_30d) as  reten_unt_30d
from 
ads_bi_reel_play_user_retention_mid
group by 1,2,3,4,5,6,7


建表语句
CREATE TABLE ads.`ads_bi_reel_play_user_retention_mid_new` (
   user_type int comment '1：新用户,2:老用户',
  `platform` string  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
    `app_language` varchar(65533)  COMMENT "app语言",
	  `channel` varchar(65533)  COMMENT "媒体渠道",
  `module_name` varchar(65533)  COMMENT "模块名称",  
    `scene` varchar(65533)  COMMENT "场景",  
	page_from varchar(65533)  COMMENT "来源",
   reten_unt_1d binary comment '1日留存',
  reten_unt_7d binary comment '7日留存',
   reten_unt_15d binary comment '15日留存',
   reten_unt_30d binary comment '30日留存'
)  
COMMENT "reel_play 用户留存数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
*/