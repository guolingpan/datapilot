



 insert overwrite dwm.dwm_ad_click_ad_lp_1h  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
  --   select sum(pv_cnt),sum(click_cnt)
 select 
 date(a.create_time) as dt ,
 hour(a.create_time) as hours,
 md5(concat_ws('-', a.campaign_id,a.platform,a.country_code,
  -- 归因表的维度----
 b.channel ,
 b.invest  ,
b.campaign_name  ,
b.account_id  ,
b.optimizer ,
b.short_play_id,
b.short_play_code
)) as md5_key,
 a.campaign_id,
 a.platform,
 a.country_code,
 -- 归因表的维度----
 b.channel ,
 b.invest  ,
b.campaign_name  ,
b.account_id  ,
b.optimizer ,
b.short_play_id,
b.short_play_code,
 count(if( a.event_type=1 , 1,null)) as pv_cnt,
  count(if( a.event_type=2 , 1,null)) as click_cnt,
  min(a.create_time) fst_tm,
  max(a.create_time) lst_tm,
  now() as  etl_tm
from dwd.dwd_ad_mg_click_ad_lp_view a 
left join 
dim.dim_mg_campaign_info_view b 
on a.campaign_id=b.campaign_id
 where dt='${date_var}'
 and a.campaign_id is not null and  a.campaign_id !=''
 -- and campaign_id not REGEXP '[^0-9]'-- dwd层表已经 过滤掉上报成字符串的测试数据 ------
 group by 1,2,3,4,5,6,7,8,9,10,11,12,13 
;



/* 旧代码
jjj
 insert overwrite dwm.dwm_ad_click_ad_lp_1h  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
 select 
 date(create_time) as dt ,
 md5(concat_ws('-', campaign_id,platform,country_code )) as md5_key,
 campaign_id,
 platform,
 country_code,
 count(if( event_type=1 , 1,null)) as pv_cnt,
  count(if( event_type=2 , 1,null)) as click_cnt,
  min(create_time) fst_tm,
  max(create_time) lst_tm,
  now() as  etl_tm
from dwd.dwd_ad_mg_click_ad_lp_view 
 where dt='${date_var}'
 and campaign_id is not null and  campaign_id !=''
 -- and campaign_id not REGEXP '[^0-9]'-- dwd层表已经 过滤掉上报成字符串的测试数据 ------
 group by 1,2,3,4,5 ;
 
 */