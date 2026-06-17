
/*
		
1.三方支付入口展示	third_party_payment_show	点击三方支付入口展示时上报
2.点击三方支付入口	third_party_payment_click	点击三方支付入口时上报		
3.请求H5支付页面	third_party_payment_page_request	请求H5支付页面时上报
4.H5支付页面展示成功	third_party_payment_page_show	H5支付页面展示成功时上报
5.点击H5支付页立即支付按钮	third_party_payment_pay_now_click	点击H5支付页立即支付按钮时上报
		*/
			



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
 from dwd.dwd_flow_app_event_all_user  a
where a.dt='${date_var}'
and a.event_name in
  ('third_party_payment_show','third_party_payment_click','third_party_payment_page_request','third_party_payment_page_show','third_party_payment_pay_now_click')  
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序

 ) a  where  a.rk_desc=1
) 


  insert overwrite table  dwm.`dwm_user_trade_third_party_payment_info_1d`  partition(dt='${date_var}')   
select
           a.event_name,
           a.user_id,
      a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
	  
	get_json_object(a.event_extra,'$.scene') as scene,
    get_json_object(a.event_extra,'$.from') as page_from,
	cast(get_json_object(a.event_extra,'$.product_id') as int) as product_id,
	get_json_object(a.event_extra,'$.sku') as sku,
 get_json_object(a.event_extra,'$.template_id') as template_id,
 get_json_object(a.event_extra,'$.sort') as sort,
 get_json_object(a.event_extra,'$.payment_method') as payment_method,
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
from  third_user a
   inner join
--  关联账户表---
dim.dim_user_account_view b
on a.user_id=  b.user_id   
where a.dt='${date_var}'  and a.user_id !=0
group by 1,2,3,4,5,6,7,8,9,10,11  ,12,13,14  ,15,16,17,18,19,20,21
union all 
-- -------------用户id =0的部分-------------------------
select     
           a.event_name,
           a.user_id,
      a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
	  
	get_json_object(a.event_extra,'$.scene') as scene,
    get_json_object(a.event_extra,'$.from') as page_from,
	cast(get_json_object(a.event_extra,'$.product_id') as int) as product_id,
	get_json_object(a.event_extra,'$.sku') as sku,
 get_json_object(a.event_extra,'$.template_id') as template_id,
 get_json_object(a.event_extra,'$.sort') as sort,
 get_json_object(a.event_extra,'$.payment_method') as payment_method,
	   null as reg_tm, -- 用户注册时间 
	   null as reg_days ,-- 活跃时间与注册时间差  
	   null as reg_device_id,
       null as reg_country_code,
       null as reg_platform,
       null as fst_unlock_sp_id,
       cast(sum(get_json_object(a.event_extra,'$.amount')) as decimal(20,6)) as  pay_amt,  --  
       count(1) as pay_cnt,
       min(a.server_time)  as fst_tm, 
       max(a.server_time)  as lst_tm,
	   now() as etl_tm
from  third_user a
where a.dt='${date_var}'  and a.user_id =0
group by 1,2,3,4,5,6,7,8,9,10,11  ,12,13,14  ,15,16,17,18,19,20,21
 





/* 替换后的脚本  因为三方支付的数据有的用户id为0 是属于正常的情况 ----------------------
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
	    u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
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
	    u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
	   row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field )  as rk_desc,
       a.server_time --  数据上报时间 
 from dwd.dwd_flow_app_event_all_user  a 
where a.dt='${date_var}'
and a.event_name in
  ('third_party_payment_show','third_party_payment_click','third_party_payment_page_request','third_party_payment_page_show','third_party_payment_pay_now_click')  
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
 ) a  where  a.rk_desc=1
) 


  insert overwrite table  dwm.`dwm_user_trade_third_party_payment_info_1d`  partition(dt='${date_var}')   
select
           a.event_name,
           a.user_id,
      a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
	  
	get_json_object(a.event_extra,'$.scene') as scene,
    get_json_object(a.event_extra,'$.from') as page_from,
	cast(get_json_object(a.event_extra,'$.product_id') as int) as product_id,
	get_json_object(a.event_extra,'$.sku') as sku,
 get_json_object(a.event_extra,'$.template_id') as template_id,
 get_json_object(a.event_extra,'$.sort') as sort,
 get_json_object(a.event_extra,'$.payment_method') as payment_method,

          a.u_create_time as reg_tm,
           datediff(a.dt,a.u_create_time) as reg_days,
           a.u_device_id as reg_device_id,
           a.u_country_code as reg_country_code,
           a.u_platform as reg_platform,
           a.u_short_play_id as fst_unlock_sp_id,

       cast(sum(get_json_object(a.event_extra,'$.amount')) as decimal(20,6)) as  pay_amt,  --  
       count(1) as pay_cnt,
       min(a.server_time)  as fst_tm, 
       max(a.server_time)  as lst_tm,
	   now() as etl_tm
from  third_user a
group by 1,2,3,4,5,6,7,8,9,10,11  ,12,13,14  ,15,16,17,18,19,20,21


*/
/* 建表语句

CREATE TABLE dwm.`dwm_user_trade_third_party_payment_info_1d` (
  `event_name` varchar(65533)  COMMENT "事件名称",
  `user_id` bigint  COMMENT "用户id",
  `platform` int  COMMENT "手机系统（android，ios)",
  `os_version` varchar(65533)  COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533)  COMMENT "系统语言",
  `app_language` varchar(65533)  COMMENT "界面语言",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `scene` varchar(65533)  COMMENT "H5端内：app
H5端外：app_out
官网：official_web
其他：other",
  `page_from` varchar(65533)  COMMENT "我的页面：profile
我的-充值页：recharge
剧集解锁页面：ads_coins
官网：official_web
其他：other",
  `product_id` int  COMMENT "传入后台该位置的商品id",
  `sku` varchar(65533)  COMMENT "传本次创建订单sku_id",
  `template_id` varchar(65533)  COMMENT "传入当前sku对应的后台sku模板id",
  `sort` varchar(65533)  COMMENT "内购：inapp
订阅：subscribe
三方支付：tripartite",
  `payment_method` varchar(65533)  COMMENT "google、apple、第三方支付的支付方式根据接口返回的进行回传(例如：paypal、striped等)",
  `reg_tm` string  COMMENT "用户注册时间",
  `reg_days` int  COMMENT "活跃时间与注册时间差",
  `reg_device_id` varchar(65533)  COMMENT "设备id",
  `reg_country_code` varchar(65533)  COMMENT "注册国家",
  `reg_platform` int  COMMENT "注册平台 1：android 2：ios 0:other",
  `fst_unlock_sp_id` int  COMMENT "首次解锁剧id",
  `pay_amt` decimal(20, 6)  COMMENT "充值金额（本地货币） ",
  `pay_cnt` int  COMMENT "支付次数",
  `fst_tm` string  COMMENT "首次活跃时间",
  `lst_tm` string  COMMENT "末次活跃时间",
  `etl_tm` string  COMMENT "清洗时间"
) COMMENT "三方支付轻度汇总表，5个事件的"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
*/
