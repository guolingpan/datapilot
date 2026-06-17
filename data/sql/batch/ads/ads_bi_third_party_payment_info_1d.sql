
	
-- ---------------表 1和 2 已经实现 -----------------		
insert overwrite table ads.`ads_bi_third_party_payment_info_1d`	 partition(dt='${date_var}')             
select 
nvl(platform,0),
nvl(country_code , ''),
nvl(app_version,   ''),
nvl(app_language,  ''),
nvl(scene,         ''),
nvl(page_from,     ''),
bitmap_agg(if(event_name='third_party_payment_show',a.user_id,null)) as show_unt,
count(if(event_name='third_party_payment_show',a.user_id,null)) as show_cnt,
bitmap_agg(if(event_name='third_party_payment_click',a.user_id,null)) as click_unt,
count(if(event_name='third_party_payment_click',a.user_id,null)) as click_cnt,
bitmap_agg(if(event_name='third_party_payment_page_request',a.user_id,null)) as request_h5_unt,
count(if(event_name='third_party_payment_page_request',a.user_id,null)) as   request_h5_cnt,
bitmap_agg(if(event_name='third_party_payment_page_show',a.user_id,null)) as h5_show_unt,
count(if(event_name='third_party_payment_page_show',a.user_id,null)) as h5_show_cnt,
bitmap_agg(if(event_name='third_party_payment_pay_now_click',a.user_id,null)) as pay_click_unt,
count(if(event_name='third_party_payment_pay_now_click',a.user_id,null)) as pay_click_cnt,
sum(b.pay_amt) as pay_amt ,
sum(b.pay_cnt)  as pay_cnt,

now() as etl_tm
from dwm.dwm_user_trade_third_party_payment_info_1d a 
left join 
-- ---三方支付的收入-------------
(select dt,user_id,sum(pay_amt) as pay_amt,sum(pay_cnt)pay_cnt from   dwm.dwm_trade_user_order_1d 
 where  dt='${date_var}' and 
  order_type not in (1,2)
  and order_status in (2,5)
  group by  1,2
  )  b 
  on a.dt=b.dt and a.user_id=b.user_id 
where a.dt = '${date_var}'
group by 1,2,3,4,5,6;
 
		
		
		
		/*

  hive建表语句
CREATE TABLE ads.`ads_bi_third_party_payment_info_1d` (
  `platform` int  COMMENT "手机系统（android，ios)",
   `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `app_language` varchar(65533)  COMMENT "界面语言",
 `scene` varchar(65533)  COMMENT "H5端内：app H5端外：app_out 官网：official_web 其他：other",
  `page_from` varchar(65533)  COMMENT "我的页面：profile 我的-充值页：recharge 剧集解锁页面：ads_coins 官网：official_web 其他：other",
 show_unt binary comment '三方支付入口展示人数',
   show_cnt int comment '三方支付入口展示次数',
 click_unt binary comment '三方支付入口展示人数',
   click_cnt int comment '三方支付入口点击次数',
   request_h5_unt binary comment 'h5请求人数',
   request_h5_cnt int comment 'h5请求次数',
    h5_show_unt binary comment 'H5支付页面展示人数',
   h5_show_cnt int comment 'H5支付页面展示次数',
    pay_click_unt binary comment 'H5支付页点击人数',
   pay_click_cnt int comment 'H5支付页点击次数',
   pay_amt decimal(20,6) comment '三方支付收入',
   pay_cnt int comment'三方支付次数',
  `etl_tm` string  COMMENT "清洗时间"
) 
COMMENT "三方支付页面展示点击统计表"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet




 sr建表


CREATE TABLE `ads_bi_third_party_payment_info_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `platform` int(11)  COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",
  `app_language` varchar(65533)  COMMENT "界面语言",
  `scene` varchar(65533)  COMMENT "H5端内：app H5端外：app_out 官网：official_web 其他：other",
  `page_from` varchar(65533)  COMMENT "我的页面：profile 我的-充值页：recharge 剧集解锁页面：ads_coins 官网：official_web 其他：other",
  `show_unt` bitmap NULL COMMENT "三方支付入口展示人数",
  `show_cnt` int(11) NULL COMMENT "三方支付入口展示次数",
  `click_unt` bitmap NULL COMMENT "三方支付入口展示人数",
  `click_cnt` int(11) NULL COMMENT "三方支付入口点击次数",
  `request_h5_unt` bitmap NULL COMMENT "h5请求人数",
  `request_h5_cnt` int(11) NULL COMMENT "h5请求次数",
  `h5_show_unt` bitmap NULL COMMENT "H5支付页面展示人数",
  `h5_show_cnt` int(11) NULL COMMENT "H5支付页面展示次数",
  `pay_click_unt` bitmap NULL COMMENT "H5支付页点击人数",
  `pay_click_cnt` int(11) NULL COMMENT "H5支付页点击次数",
     pay_amt decimal(20,6) comment '三方支付收入',
   pay_cnt int(11) comment'三方支付次数',
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
primary KEY(`dt`, `platform`,country_code,app_version,app_language,scene,page_from)
COMMENT "三方支付页面展示点击统计表"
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