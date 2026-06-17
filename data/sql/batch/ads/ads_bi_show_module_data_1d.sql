









 insert overwrite table ads.ads_bi_show_module_data_1d partition(dt)
select  
a.user_type,
a.platform,
a.country_code, 
a.app_version, 
a.app_language,
a.channel,
a.module_name,
a.dau,
a.show_unt,
a.show_cnt,
a.watch_short_unt,
a.watch_short_cnt,
a.watch_eff_short_unt,
a.watch_times,
a.iap_unt,
a.iap_amt ,
a.sub_unt,
a.sub_amt ,
a.ad_unt,
a.ad_amt ,
a.pay_unt,   -- 付费人数 
a.total_amt ,-- 总收入
b.reten_unt_1d,
b.reten_unt_7d,
b.reten_unt_15d,
b.reten_unt_30d,
now() as etl_tm,
a.dt 
from 
(select 
dt,
user_type,
platform,
country_code, 
app_version, 
app_language,
channel,
module_name,
bitmap_union(dau) dau,
bitmap_union(show_unt) show_unt,
sum(show_cnt) show_cnt,
bitmap_union(watch_short_unt) watch_short_unt,
sum(watch_short_cnt) watch_short_cnt,
bitmap_union(watch_eff_short_unt) watch_eff_short_unt,
sum(watch_times) watch_times,
bitmap_union(iap_unt) iap_unt,
sum(iap_amt) iap_amt ,
bitmap_union(sub_unt) sub_unt,
sum(sub_amt) sub_amt ,
bitmap_union(ad_unt) ad_unt,
sum(ad_amt) ad_amt,
bitmap_union(pay_unt) pay_unt,   -- 付费人数 
sum(total_amt) total_amt -- 总收入
from 
 ads.`ads_bi_show_module_data_1d_mid` 
 where 
 dt>=date_add('${date_var}',-30) and dt <='${date_var}'  and dt >='2025-04-19'
group by 1,2,3,4,5,6,7,8
)
 a 
 left join 
 (select dt ,user_type,country_code,app_version,app_language,channel,module_name,platform,
 (bitmap_union(reten_unt_1d)) as  reten_unt_1d,
(bitmap_union(reten_unt_7d)) as  reten_unt_7d,
 (bitmap_union(reten_unt_15d)) as  reten_unt_15d,
 (bitmap_union(reten_unt_30d)) as  reten_unt_30d
from 
ads.ads_bi_reel_play_user_retention_mid
 where  dt>=date_add('${date_var}',-30) and dt <='${date_var}' and dt >='2025-04-19'
group by 1,2,3,4,5,6,7,8
 ) b  
 on 
a.dt =b.dt and 
 nvl(a.module_name,'')=nvl(b.module_name,'')
and  nvl(a.user_type,'')=nvl(b.user_type,'') and nvl(a.platform,'') =nvl(b.platform,'')   and nvl(a.country_code,'') =nvl(b.country_code,'')
and  nvl(a.app_version,'')=nvl(b.app_version,'') and nvl(a.app_language,'') =nvl(b.app_language,'')   and nvl(a.channel,'') =nvl(b.channel,'')






/*


CREATE TABLE ads.`ads_bi_show_module_data_1d` (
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
   reten_unt_1d binary comment '1日留存',
  reten_unt_7d binary comment '7日留存',
   reten_unt_15d binary comment '15日留存',
   reten_unt_30d binary comment '30日留存',
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "reel_show曝光模块行为数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet

*/