--     获取用户媒体渠道值 -------------------
 
 insert overwrite table ads.`ads_wide_user_channel_info_td`	 partition(dt='${date_var}')  
select   user_id,channel ,now() as etl_tm
from (
select 
'${date_var}' as dt ,
match_id as user_id,
channel ,
row_number()over(partition by match_id order by dt desc ) as rk_desc
from 
ads.ads_wide_user_create_v3_1d
where  dt <='${date_var}'
and match_id is not null 
) a 
where rk_desc=1 





/*

CREATE TABLE ads.`ads_wide_user_channel_info_td` (
   user_id bigint comment '用户Id',
	  `channel` varchar(65533)  COMMENT "最新归因媒体渠道",
  etl_tm string comment '清洗时间'
)  
COMMENT " 用户归因信息表"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
*/