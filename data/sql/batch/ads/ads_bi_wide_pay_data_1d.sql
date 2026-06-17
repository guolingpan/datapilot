



insert overwrite table  ads.`ads_bi_wide_pay_data_1d` partition(dt = '${date_var}')

select ifnull(a.country_code,'other'),ifnull(b.country_name_cn,'其他') ,data_type,a.uv as pay_unt,a.pay_amt,
a.week_unt,a.month_unt,a.year_unt,a.week_amt,a.month_amt,a.year_amt,now() etl_tm
from (
SELECT
    a.dt,b.country_code, 'ad' as data_type,
    bitmap_agg( a.user_id) as uv,
	sum(a.ecpm) pay_amt,
	null as week_unt,null as month_unt,null as year_unt,null as week_amt,null as month_amt,null as year_amt 
  FROM dwm.dwm_ad_user_ad_revenue_1d a 
  left  join 
  dim.dim_user_account_view b 
  on a.user_id=b.user_id 
  WHERE a.dt = '${date_var}'
   
and ecpm >0
GROUP BY 1,2,3

union all 

SELECT
    a.dt,
    b.country_code,'inapp' as data_type,
    bitmap_agg( a.user_id) as uv,
		sum(a.pay_amt) pay_amt,	null as week_unt,null as month_unt,null as year_unt,null as week_amt,null as month_amt,null as year_amt
  FROM dwm.dwm_trade_user_order_1d  a 
  left  join 
  dim.dim_user_account_view b 
  on a.user_id=b.user_id 
  WHERE a.dt = '${date_var}'
    AND a.order_status IN (2, 5)
GROUP BY 1,2,3

union all 
SELECT
    a.dt,   b.country_code,  'sub' as data_type,
	bitmap_agg( a.user_id) as `uv`,
	  sum(a.pay_amt ) as `pay_amt`,
  bitmap_agg( case when a.duration  = 7   then a.user_id end  ) as `week_unt`,
  bitmap_agg( case when a.duration = 31   then a.user_id end  )  as `month_unt`,
  bitmap_agg( case when a.duration  = 365 then a.user_id end  ) as `year_unt`,
  sum( case when a.duration  = 7    then a.pay_amt end  ) as  `week_amt`,
  sum( case when a.duration = 31   then  a.pay_amt end  )  as `month_amt`,
  sum( case when a.duration  = 365  then a.pay_amt end  ) as  `year_amt`
  FROM dwm.dwm_trade_user_subscribe_1d  a 
  left  join 
  dim.dim_user_account_view b 
  on a.user_id=b.user_id 
  WHERE a.dt = '${date_var}' and  a.status IN (1, 2, 5)
  GROUP BY 1,2,3
  )  a 
  left join 
dim.dim_sys_country_info_view b on a.country_code=b.country_code 
 
  
  
  
  
  
  
  
 /*
    
  CREATE TABLE ads.ads_bi_wide_pay_data_1d(
 
    `country_code` string    COMMENT "国家代码",
    `country_name_cn` string     COMMENT "国家名称",
 
  `data_type` string    COMMENT "ad:广告  inapp:内购 sub:订阅",

  `pay_unt` binary   COMMENT " 付费人数		",
    `pay_amt` decimal(20, 6)   COMMENT " 总付费金额	    ",
  `week_unt` binary  COMMENT " 周卡人数	    ",
  `month_unt` binary   COMMENT " 月卡人数	    ",
  `year_unt` binary   COMMENT " 年卡人数	    ",

  `week_amt` decimal(20, 6)   COMMENT " 周卡金额	    ",
  `month_amt` decimal(20, 6)   COMMENT " 月卡金额	    ",
    `year_amt` decimal(20, 6)   COMMENT " 年卡金额	    ",
	  etl_tm string comment'清洗时间'
	 

 )
  COMMENT "用户付费数据"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
  
  
  
  
CREATE TABLE `ads_bi_wide_pay_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
    `country_code` varchar(65533) NOT NULL COMMENT "国家代码",
    `country_name_cn` varchar(65533) NOT NULL COMMENT "国家名称",
 
  `data_type` varchar(65533) NOT NULL COMMENT "ad:广告  inapp:内购 sub:订阅",

  `pay_unt` bitmap NULL COMMENT " 付费人数		",
    `pay_amt` decimal(20, 6) NULL COMMENT " 总付费金额	    ",
  `week_unt` bitmap NULL COMMENT " 周卡人数	    ",
  `month_unt` bitmap NULL COMMENT " 月卡人数	    ",
  `year_unt` bitmap NULL COMMENT " 年卡人数	    ",

  `week_amt` decimal(20, 6) NULL COMMENT " 周卡金额	    ",
  `month_amt` decimal(20, 6) NULL COMMENT " 月卡金额	    ",
    `year_amt` decimal(20, 6) NULL COMMENT " 年卡金额	    ",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
PRIMARY KEY(`dt`, `country_code`, `country_name_cn`,data_type)
COMMENT "用户付费数据"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`country_code`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
  
  
*/