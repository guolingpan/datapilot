 
 
 

  
  insert overwrite ads.`ads_bi_audiences_third_pay_data_1d_mid`
   with sub_data as (
  select  a.dt,a.user_id,a.fst_sub_user, a.country_code,a.app_language,a.platform, a.user_type,  a.order_type,
 a.product_type, a.product_id,a.product_name,
 sum( a.pay_cnt) pay_cnt,-- 支付成功次数
   sum(a.pay_amt) pay_amt,-- 支付收入
  sum(if(b.rn =1,1,0)) as 1_sub_unt,-- 首订人数
   sum(if(b.rn =2,1,0)) as 2_sub_unt,-- 2订人数
    sum(if(b.rn =3,1,0)) as 3_sub_unt,-- 3订人数
     sum(if(b.rn =4,1,0)) as 4_sub_unt,-- 4订人数
      sum(if(b.rn =5,1,0)) as 5_sub_unt,-- 5订人数
       sum(if(b.rn =6,1,0)) as 6_sub_unt,-- 6订人数
        sum(if(b.rn =7,1,0)) as 7_sub_unt,-- 7订人数
         sum(if(b.rn =8,1,0)) as 8_sub_unt,-- 8订人数
          sum(if(b.rn =9,1,0)) as 9_sub_unt,-- 9订人数
           sum(if(b.rn =10,1,0)) as 10_sub_unt,-- 10订人数
           sum(if(b.rn >10,1,0)) as over_10_sub_unt,-- 大于10订人数
           count(distinct if(a.order_status=5,a.user_id,null)) as  re_sub_unt, -- 退款人数,
           sum(if(a.order_status=5,a.pay_cnt,0)) as re_sub_cnt, -- 退款次数
           sum(if(a.order_status=5,a.pay_amt,0)) as re_pay_amt -- 退款金额
           
 from 
 (
 select a.dt,a.user_id, if(a.first_subscription=1,a.user_id,null)  as fst_sub_user,
 a.country_code,a.app_language,a.platform, if(a.dt=date(c.create_time),1,2) as user_type,  a.order_type,
  'subscription' as product_type, b.subscription_id as product_id,b.sku_id  as product_name,
  a.status as order_status,
  a.order_no,
  count(a.order_no) as pay_cnt,
           sum(a.real_dollar) as pay_amt
  from dwd.dwd_trade_subscription_user_view  a 
left join  dim.dim_sub_product_info_view b 
on a.product_id=b.product_id 
left join dim.dim_user_account_view c 
on a.user_id=c.user_id
  where  a.dt>='2026-01-09' and a.order_type in (3,4,5,6)   and a.status in (1,2,5) 
 -- and  a.user_id in (38179056) 
 group by 1,2,3,4,5,6,7,8,9,10,11,12,13
 order by dt 
 ) a 
 left join -- -----计算续订用户数---------
 ( select dt,user_id,order_no,row_number()over(partition by first_subscription_order_no,user_id order by dt)  as rn
  from  dwd.dwd_trade_subscription_user_view where dt>='2026-01-09' and order_type in (3,4,5,6)   and status in (1,2,5)  ) b 
 on a.dt=b.dt and a.user_id=b.user_id and a.order_no=b.order_no and b.dt>=a.dt
  group by 1,2,3,4,5,6,7,8,9,10,11
  order by dt, user_id
  
  ) 
 ,
 
 -- --------------获取用户首订后，后续多次订阅的指标---------------
  
reten_data as (
  select a.dt,a.user_id,
count(distinct if(b.rn=1,b.user_id,null)) as 2_reten_unt,--  首订完,二次订阅人数
count(distinct if(b.rn=2,b.user_id,null)) as 3_reten_unt,
count(distinct if(b.rn=3,b.user_id,null)) as 4_reten_unt,
count(distinct if(b.rn=4,b.user_id,null)) as 5_reten_unt,
count(distinct if(b.rn=5,b.user_id,null)) as 6_reten_unt,
count(distinct if(b.rn=6,b.user_id,null)) as 7_reten_unt,
count(distinct if(b.rn=7,b.user_id,null)) as 8_reten_unt,
count(distinct if(b.rn=8,b.user_id,null)) as 9_reten_unt,
count(distinct if(b.rn=9,b.user_id,null)) as 10_reten_unt,
count(distinct if(b.rn>=10,b.user_id,null)) as over_10_reten_unt
  from (   -- -----------三方支付的数据从26年1月9号开始才有的 
  select dt,user_id,first_subscription from   dwd.dwd_trade_subscription_user_view where dt>='2026-01-09' and first_subscription=1
  and order_type in (3,4,5,6)   and status in (1,2,5) 
  )  a 
  left join 
  (select dt,user_id,row_number()over(partition by first_subscription_order_no,user_id order by dt)  as rn
  from   dwd.dwd_trade_subscription_user_view where dt>'2026-01-09' and order_type in (3,4,5,6)   and status in (1,2,5) and first_subscription!=1 ) b 
  on a.user_id =b.user_id and b.dt>a.dt 
 group by 1 ,2 
 ) 
 
 
 
 
 
 
  select  
  a.dt,a.user_id, a.country_code,a.app_language,a.platform, a.user_type,  a.order_type,
 a.product_type, a.product_id,a.product_name,
a.pay_cnt          pay_cnt, -- 支付成功次数
a.pay_amt          pay_amt, -- 支付收入 
a.1_sub_unt               1_sub_unt, -- 首订人数 
a.2_sub_unt               2_sub_unt, -- 2订人数
a.3_sub_unt               3_sub_unt, -- 3订人数
a.4_sub_unt               4_sub_unt, -- 4订人数
a.5_sub_unt               5_sub_unt, -- 5订人数
a.6_sub_unt               6_sub_unt, -- 6订人数
a.7_sub_unt               7_sub_unt, -- 7订人数
a.8_sub_unt               8_sub_unt, -- 8订人数
a.9_sub_unt               9_sub_unt, -- 9订人数
a.10_sub_unt              10_sub_unt, -- 10订人数
a.over_10_sub_unt         over_10_sub_unt, -- 大于10订人数
a.re_sub_unt              re_sub_unt, -- 退款人数 
a.re_sub_cnt              re_sub_cnt, -- 退款次数 
a.re_pay_amt              re_pay_amt, -- 退款金额 
  b.2_reten_unt,--  首订完,二次订阅人数
  b.3_reten_unt,  
  b.4_reten_unt,    
  b.5_reten_unt, 
  b.6_reten_unt,  
  b.7_reten_unt, 
  b.8_reten_unt,   
  b.9_reten_unt, 
  b.10_reten_unt,
  b.over_10_reten_unt,
  now() as etl_tm
  from 
 sub_data a 
 left join 
 reten_data b 
 on a.dt=b.dt and a.user_id=b.user_id
 -- where a.user_id=38179056
 -- order by 1 
  
  
  
  
 
 
  /*
  
   CREATE TABLE ads.`ads_bi_audiences_third_pay_data_1d_mid` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NULL COMMENT "用户Id",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_language` varchar(65533) NULL COMMENT "语言",
  `platform` int(11) NULL COMMENT "平台",
  `user_type` int(11) NULL COMMENT "1：新用户 2：老用户",
  `order_type` int(11) NULL COMMENT "三方支付类型",
  `product_type` varchar(65533) NULL COMMENT "  inapp:内购 subscription:订阅",
  `product_id` int(11) NULL COMMENT "商品Id",
  `product_name` varchar(65533) NULL COMMENT "商品名称",
  `pay_cnt` int(11) NULL COMMENT " 付费次数		",
  `pay_amt` decimal(20, 6) NULL COMMENT " 总付费金额	    ",
  `1_sub_unt` int(11) NULL COMMENT "首订人数",
  `2_sub_unt` int(11) NULL COMMENT " 2订人数 ",
  `3_sub_unt` int(11) NULL COMMENT " 3订人数 ",
  `4_sub_unt` int(11) NULL COMMENT " 4订人数 ",
  `5_sub_unt` int(11) NULL COMMENT " 5订人数 ",
  `6_sub_unt` int(11) NULL COMMENT " 6订人数 ",
  `7_sub_unt` int(11) NULL COMMENT " 7订人数 ",
  `8_sub_unt` int(11) NULL COMMENT " 8订人数 ",
  `9_sub_unt` int(11) NULL COMMENT " 9订人数 ",
  `10_sub_unt` int(11) NULL COMMENT "10订人数",
  `over_10_sub_unt` int(11) NULL COMMENT "大于10订人数",
  `re_pay_unt` int(11) NULL COMMENT " 退款人数		",
  `re_pay_cnt` int(11) NULL COMMENT " 退款次数		",
  `re_pay_amt` decimal(20, 6) NULL COMMENT " 退款金额	    ", 
  `2_reten_unt` int(11) NULL COMMENT "2订留存人数",
  `3_reten_unt` int(11) NULL COMMENT " 3订留存人数 ",
  `4_reten_unt` int(11) NULL COMMENT " 4订留存人数 ",
  `5_reten_unt` int(11) NULL COMMENT " 5订留存人数 ",
  `6_reten_unt` int(11) NULL COMMENT " 6订留存人数 ",
  `7_reten_unt` int(11) NULL COMMENT " 7订留存人数 ",
  `8_reten_unt` int(11) NULL COMMENT " 8订留存人数 ",
  `9_reten_unt` int(11) NULL COMMENT " 9订留存人数 ",
  `10_reten_unt` int(11) NULL COMMENT " 10订留存人数 ",
  over_10_reten_unt int(11) NULL COMMENT " 10订+留存人数 ",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
DUPLICATE KEY(`dt`, `user_id`)
COMMENT "三方支付-订阅用户付费数据"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);

*/