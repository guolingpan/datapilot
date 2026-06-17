



insert overwrite dim.dim_admob_amt_fix_rate_info  PARTITION(dt='${date_var}')

with ad_revenue as (-- 要先去重
   select a.dt, 
        a.user_id,
       a.event_extra,
	   a.app_version
 from dwd.dwd_flow_app_event_all_view  a 
where a.dt>='${date_var}' and a.dt<='${date_var}'
and a.event_name in ('ad_revenue')  
 -- 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
 
)

select
 a.dt
 ,ifnull(a.country_code,'') as country_code
 , ifnull(a.ad_unit,'')  ad_unit
 ,COALESCE(admob_real_amt/ad_amt,1) rate
 ,now() as etl_tm 
from
(

--  业务库 admob广告收益 --- 
SELECT dt,country as country_code,ad_unit, sum(estimated_earnings) as admob_real_amt
FROM   dwd.dwd_ad_mg_admob_income_view
where dt  >= '${date_var}' and dt<='${date_var}'
group by 1 ,2,3
) a
inner join
(  select
         a.dt
        ,ifnull(b.country_code,'') as country_code
        ,ifnull(get_json_object(a.event_extra,"$.ad_unit_id"),'')       ad_unit
     ,sum( if(app_version in ('1.0.9','1.1.0'), get_json_object(a.event_extra,"$.ecpm")/1000000, get_json_object(a.event_extra,"$.ecpm") ))    ad_amt
    from ad_revenue a 
	left join 
	dim.dim_user_account_view b 
	on a.user_id=b.user_id 
  --  where a.dt  =  '${date_var}'  
    group by 1,2,3
) b on a.dt = b.dt and a.country_code= b.country_code and a.ad_unit = b.ad_unit;








/* 旧的脚本



with ad_impressions as (-- 要先去重
   select a.dt, 
        a.user_id,
       a.event_extra
 from dwd.dwd_flow_app_event_all_view  a 
where a.dt='${date_var}'
and a.event_name in ('ad_impressions')  
 -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
 
)


select
 a.dt
 ,a.country_code
 ,a.ad_unit
 ,COALESCE(admob_real_amt/ad_amt,1) rate
 ,now() as etl_tm 
from
(

--  业务库 admob广告收益 --- 
SELECT dt,country as country_code,ad_unit, sum(estimated_earnings) as admob_real_amt
FROM   dwd.dwd_ad_mg_admob_income_view
where dt  = '${date_var}'
group by 1 ,2,3
) a
inner join
(  select
         a.dt
        ,b.country_code
        ,get_json_object(a.event_extra,"$.ad_unit_id")       ad_unit
        ,sum(get_json_object(a.event_extra,"$.ecpm"))        ad_amt
    from ad_impressions a 
	left join 
	dim.dim_user_account_view b 
	on a.user_id=b.user_id 
    where a.dt  =  '${date_var}'  
    group by 1,2,3
) b on a.dt = b.dt and a.country_code= b.country_code and a.ad_unit = b.ad_unit;


*/



 /*
create table dim.dim_admob_amt_fix_rate_info
(
 `dt` date not null COMMENT "统计日期",
 `country_code` varchar(20) NULL DEFAULT "" COMMENT "国家",
`ad_unit` varchar(200) NULL COMMENT "广告单元id",
rate comment 'admob收益/ad_impressions',
etl_tm comment 'etl时间'
) ENGINE=OLAP 
 comment '广告明细收益比例，admob收益表除以ad_impressionss'
 duplicate KEY(`dt`,country_code,ad_unit)
DISTRIBUTED BY HASH(`country_code`,ad_unit) BUCKETS 3 
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
*/