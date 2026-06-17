



/*
		
1.三方支付入口展示	third_party_payment_show	点击三方支付入口展示时上报
2.点击三方支付入口	third_party_payment_click	点击三方支付入口时上报		
3.请求H5支付页面	third_party_payment_page_request	请求H5支付页面时上报
4.H5支付页面展示成功	third_party_payment_page_show	H5支付页面展示成功时上报
5.点击H5支付页立即支付按钮	third_party_payment_pay_now_click	点击H5支付页立即支付按钮时上报
		*/
			
SET enable_spill = true;
 
-- ------------------------------
set query_timeout = 900;

   insert overwrite dwm.`dwm_user_trade_third_party_payment_info_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法--- 
with third_user as (-- 要先去重
   select a.dt, 
       a.platform,
       a.user_id,
       a.event_id,
	   a.event_name,
	   a.os_version,
       a.sys_language,
       a.country_code,
	   a.app_language,
	   a.app_version, 
       a.event_extra,
       a.server_time --  数据上报时间 
 from dwd.dwd_flow_app_event_all_view  a 
where a.dt='${date_var}'
and a.event_name in
  ('third_party_payment_show','third_party_payment_click','third_party_payment_page_request','third_party_payment_page_show','third_party_payment_pay_now_click')  
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
 
)

 select 
 dt,  
md5(concat_ws('-', event_name,user_id,platform,os_version,sys_language,app_language,country_code,app_version,scene,page_from,
product_id,sku,template_id,sort,payment_method )) as md5_key,
 event_name,user_id,platform,os_version,sys_language,app_language,country_code,app_version,scene,page_from,
product_id,sku,template_id,sort,payment_method ,
 reg_tm, reg_days, reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,
 pay_amt, pay_cnt,fst_tm, lst_tm, 
 now() as etl_tm 
 from 
(
select     a.dt,
          a.event_name,
           a.user_id,
       a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
      cast(parse_json(event_extra) -> 'scene' as string ) as `scene`, -- 
      cast(parse_json(event_extra) -> 'from' as string ) as `page_from`, --  string 		   
      cast(parse_json(event_extra) -> 'product_id' as int ) as  product_id,  --  
	  cast(parse_json(event_extra) -> 'sku' as string ) as `sku` ,--  string 		   
	  cast(parse_json(event_extra) -> 'template_id' as string ) as template_id,--   string
      cast(parse_json(event_extra) -> 'sort' as string ) as  sort,  --  
	  cast(parse_json(event_extra) -> 'payment_method' as string ) as payment_method,--   string
	   b.create_time as reg_tm, -- 用户注册时间 
	   datediff(a.dt,date(b.create_time)) as reg_days ,-- 活跃时间与注册时间差  
	   b.device_id as reg_device_id,
       b.country_code as reg_country_code,
       b.platform as reg_platform,
       b.short_play_id as fst_unlock_sp_id,
       cast(sum(cast(parse_json(event_extra) -> 'amount' as string )) as decimal(20,6)) as  pay_amt,  --  
       count(1) as pay_cnt,
       min(a.server_time)  as fst_tm, 
       max(a.server_time)  as lst_tm
        
from  third_user a
   left  join 
--  关联账户表--- 
dim.dim_user_account_view b 
on a.user_id=  b.user_id
where   a.dt='${date_var}'
group by 1,2,3,4,5,6,7,8,9,10,11  ,12,13,14  ,15,16,17,18,19,20,21,22
) a ;
 



