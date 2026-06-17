
/*
		
1.三方支付入口展示	third_party_payment_show	点击三方支付入口展示时上报
2.点击三方支付入口	third_party_payment_click	点击三方支付入口时上报		
3.请求H5支付页面	third_party_payment_page_request	请求H5支付页面时上报
4.H5支付页面展示成功	third_party_payment_page_show	H5支付页面展示成功时上报
5.点击H5支付页立即支付按钮	third_party_payment_pay_now_click	点击H5支付页立即支付按钮时上报
		*/
		

 
with 
 third_data as (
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
 from (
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
row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field )  as rk_desc,
a.server_time --  数据上报时间 
 from  
 test.dwd_flow_app_event_all_view_new a  -- 最初的视图逻辑，没有union all的  创建视图的时候有指定了字段注释那些
 -- test.dwd_flow_app_event_all_view_new_lq  a -- 跑不出来数据，创建视图的时候有指定了字段注释那些
-- test.`dwd_flow_app_event_all_view_test` a --  跑的通 --有union all 创建视图没有指定字段的 -- 

 -- test.dwd_flow_app_event_all_view_copy a  -- 跑不出来的 有union all 逻辑的，创建视图的时候有指定了字段注释那些
 -- test.dwd_flow_app_event_all_view  a  -- ，没有union all的 创建视图没有指定字段的 -- 
where a.dt='${date_var}' 
and a.event_name in
  ('third_party_payment_page_show','third_party_payment_pay_now_click')  
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
 ) a  where  a.rk_desc=1
 


 )

 
insert overwrite  table test.`test_dwm_user_trade_third_party_payment_info_1d`  partition(dt='${date_var}')  	
select   a.event_name,
         a.user_id,
      a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
    get_json_object(a.event_extra,'$.scene') as scene,
    get_json_object(a.event_extra,'$.from') as page_from,
	cast(get_json_object(a.event_extra,'$.product_id') as int) as product_id,
	get_json_object(a.event_extra,'$.sku') as sku,
 get_json_object(a.event_extra,'$.template_id') as template_id,
 get_json_object(a.event_extra,'$.sort') as sort,
 get_json_object(a.event_extra,'$.payment_method') as payment_method,
         -- null ,null ,null ,null ,null ,null ,
	  b.create_time as reg_tm, -- 用户注册时间 
	  datediff(a.dt,date(b.create_time)) as reg_days ,-- 活跃时间与注册时间差  
	  b.device_id as reg_device_id,
      b.country_code as reg_country_code,
      b.platform as reg_platform,
      b.short_play_id as fst_unlock_sp_id,
       cast(sum(get_json_object(a.event_extra,'$.amount')) as decimal(20,6)) as  pay_amt,  --  
       count(1) as pay_cnt,
       min(a.server_time)  as fst_tm, 
       max(a.server_time)  as lst_tm,
	   now() as etl_tm
from  
third_data a 
 left join
-- ( select  dt,user_id from   dwm.dwm_trade_user_order_1d where  dt='${date_var}' group by 1,2 limit  2 ) b 
(select create_time, dt,device_id,country_code,platform,short_play_id,user_id from dim.dim_user_account_view  ) b
on a.user_id=  b.user_id   
where a.dt='${date_var}' 
group by 1,2,3,4,5,6,7,8,9,10,11  ,12,13,14  ,15, 16 , 17,18,19,20,21;
-- 11







/*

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
 from (
select a.dt, 
a.system_name as platform,
a.uid as user_id,
a.event_id,
a.event_name,
a.os_version,
a.language as sys_language,
a.country_code,
a.app_language,
a.app_version, 
a.event_extra,
row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field )  as rk_desc,
a.server_time --  数据上报时间 
 from src.src_app_event_all  a 
where a.dt='${date_var}'
and a.event_name in
  ('third_party_payment_page_show','third_party_payment_pay_now_click')  
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
 ) a  where  a.rk_desc=1

 
 */