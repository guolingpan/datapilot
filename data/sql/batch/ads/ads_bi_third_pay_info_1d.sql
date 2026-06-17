



insert overwrite table ads.`ads_bi_third_pay_info_1d`	 partition(dt='${date_var}')   
select 

cast(sku_id as int) as sku_id,
nvl(platform,0) platform,
nvl(country_code,'') country_code,
nvl(app_version,'') app_version,
nvl(app_language,'')  app_language,
bitmap_agg( user_id) as pay_unt,
count(1) as pay_cnt,
sum(pay_amt) as pay_amt,
sum(pay_net_amt) as pay_net_amt,
now() as etl_tm
 from 
dwm.dwm_trade_user_order_1d 
 where  dt='${date_var}' and 
  order_type not in (1,2)
  and order_status in (2,5)
 group by 1,2,3,4,5;





		
/*
  hive建表语句
CREATE TABLE ads.`ads_bi_third_pay_info_1d` (
sku_id  int comment '支付商品id',
  `platform` int  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `app_language` varchar(65533)  COMMENT "界面语言",
 pay_unt binary comment '三方支付人数',
   pay_cnt int comment '三方支付次数',
 pay_amt decimal(20,6) comment '三方支付金额',
 pay_net_amt decimal(20,6) comment '扣除通道费后三方支付金额',
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "三方支付金额统计表"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
 


 
 sr建表


CREATE TABLE `ads_bi_third_pay_info_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `platform` int(11)  COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `app_language` varchar(65533)  COMMENT "界面语言",
 `pay_unt` bitmap NULL COMMENT "三方支付人数",
  `pay_cnt` int(11) NULL COMMENT "三方支付次数",
   pay_amt decimal(20,6) comment '三方支付金额',
 pay_net_amt decimal(20,6) comment '扣除通道费后三方支付金额',
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`, `platform`,country_code,app_version,app_language)
COMMENT "三方支付金额统计表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`platform`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
*/