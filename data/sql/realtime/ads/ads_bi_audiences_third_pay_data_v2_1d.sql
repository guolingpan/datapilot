 
   
insert overwrite ads.ads_bi_audiences_third_pay_data_v2_1d PARTITION(dt='${date_var}')
with au as ( -- 受众用户 -----------
select dt,user_id,audience_id from (
select  dt,user_id,audience_id,event_time,ROW_NUMBER()over(partition by user_id order by event_time desc ) as rn 
from dwd.dwd_flow_app_audiences_event_view  
where dt='${date_var}' -- and user_id in(13750613  ,37886329)
) a where rn=1 
 ) ,
 
  
 
 -- --------------收入数据合并--------------
  base_data as (
 -- 内购的----------
 select dt,user_id,order_type,pay_time as create_time, dollar as pay_amt,1 as tps,
 ifnull(a.country_code,'other') country_code,ifnull(a.app_language,'other') app_language,ifnull(a.platform,0) platform
 from dwd.dwd_trade_bs_order_view a 
    where   dt<='${date_var}' and a.order_type in (3,4,5,6)  and a.order_status in (2 ,5) -- and user_id=20480169
   
 union all    
 -- --------订阅的-------------
select dt,user_id, order_type, create_time,a.real_dollar as pay_amt ,2 as tps ,
ifnull(a.country_code,'other') country_code,ifnull(a.app_language,'other') app_language,ifnull(a.platform,0) platform
  from dwd.dwd_trade_subscription_user_view  a 
  where  a.dt>='2026-01-09'  and dt<='${date_var}'
  and a.order_type in (3,4,5,6)   and a.status in (1,2,5) --  and user_id=20480169 order by dt 
     
     
)
,
 -- 计算首次付费指标（当天首次收入,不管是内购还是订阅）
fst_pay as (
  select 
        d.dt,
		d.order_type,
		d.country_code,d.app_language,d.platform,
        d.user_id as fst_pay_user,
    d.pay_amt as  fst_pay_amt
    from base_data d
   inner join 
  (select user_id,order_type,country_code,app_language,platform,create_time from  base_data 
  qualify row_number()over(partition by user_id order by create_time  ) =1
  ) f 
  on d.user_id = f.user_id and f.create_time = d.create_time and d.order_type=f.order_type  --  关联条件==》时间精确到时分秒以及支付类型
  and d.country_code=f.country_code and d.app_language=f.app_language and d.platform=f.platform
)
, -- 首次订阅收入--- 
fst_sub  as (

    select 
        d.dt,
		d.order_type,
        d.user_id as fst_sub_user,
        d.pay_amt as fst_sub_amt
    from base_data d
   inner join 
  (select user_id,order_type,  create_time from  base_data where tps=2  qualify row_number()over(partition by user_id order by create_time  ) =1  ) f 
  on d.user_id = f.user_id and f.create_time = d.create_time and d.order_type=f.order_type
    where d.tps=2
 
)

, -- 首次内购收入--- 
fst_inapp  as (
    select 
        d.dt,
		d.order_type,
        d.user_id as fst_inapp_user,
       d.pay_amt  as fst_inapp_amt
    from base_data d
   inner join 
  (select user_id,order_type, create_time from  base_data where tps=1   qualify row_number()over(partition by user_id order by create_time  ) =1 ) f 
  on d.user_id = f.user_id and f.create_time = d.create_time and d.order_type=f.order_type
    where d.tps=1
		 
)
 
,
-- 计算续费指标（当天有订阅且非首次）
renew as (
    select 
        d.dt,
        d.user_id as renew_user,
	     	d.order_type,
        sum(d.pay_amt) as renew_amt,
		'subscription' as product_type
    from base_data d
 inner  join (select user_id,order_type,dt as  fst_any_dt from  base_data where tps=2   qualify row_number()over(partition by user_id order by create_time  ) =1)  f 
    on d.user_id = f.user_id   and d.order_type=f.order_type 
	  and f.fst_any_dt < d.dt
    where d.tps=2
    group by 1,2,3
)


,


 -- 计算持续内购指标（当天有内购且非首次）
continued_inapp  as (
    select 
        d.dt,
        d.user_id as continued_user,
		 d.order_type,
        sum(d.pay_amt) as continued_amt,
		'inapp' as product_type
    from base_data d
 inner  join (select user_id,order_type,dt fst_any_dt from  base_data where tps=1  qualify row_number()over(partition by user_id order by create_time  ) =1)  f 
    on d.user_id = f.user_id   and d.order_type=f.order_type 
	and f.fst_any_dt < d.dt
    where d.tps=1
    group by 1,2,3
)
 

,


order_data as 
 
 (
 -- ----------------------内购与订阅的数据汇总 ------------------------------
select a.dt,
a.user_id,
ifnull(a.country_code,'other') country_code,ifnull(a.app_language,'other') app_language,ifnull(a.platform,0) platform,
a.user_type,a.order_type,
sum(a.pay_cnt)  pay_cnt ,sum(a.pay_amt) as pay_amt ,
sum(1_sub_unt) as 1_sub_unt,-- 首订人数
sum(2_sub_unt) as 2_sub_unt,-- 2订人数
sum(3_sub_unt) as 3_sub_unt,-- 3订人数
sum(4_sub_unt) as 4_sub_unt,-- 4订人数
sum(5_sub_unt) as 5_sub_unt,-- 5订人数
sum(6_sub_unt) as 6_sub_unt,-- 6订人数
sum(7_sub_unt) as 7_sub_unt,-- 7订人数
sum(8_sub_unt) as 8_sub_unt,-- 8订人数
sum(9_sub_unt) as 9_sub_unt,-- 9订人数
sum(10_sub_unt) as 10_sub_unt,-- 10订人数
sum(over_10_sub_unt) as over_10_sub_unt,-- 大于10订人数
sum(re_pay_unt) as re_pay_unt,
sum(re_pay_cnt) as re_pay_cnt,
sum(re_pay_amt) as re_pay_amt,

-- 留存指标
sum(2_reten_unt) 2_reten_unt,                                    
sum(3_reten_unt) 3_reten_unt,  
sum(4_reten_unt) 4_reten_unt,    
sum(5_reten_unt) 5_reten_unt, 
sum(6_reten_unt) 6_reten_unt,  
sum(7_reten_unt) 7_reten_unt, 
sum(8_reten_unt) 8_reten_unt,   
sum(9_reten_unt) 9_reten_unt, 
sum(10_reten_unt)10_reten_unt,
sum(over_10_reten_unt)over_10_reten_unt,

-- --------新增的指标---------
sum(fst_inapp_unt) as fst_inapp_unt,
sum(fst_inapp_amt) as fst_inapp_amt,
sum(continued_unt ) as continued_unt,
sum(continued_amt) as continued_amt,
-- -----------订阅的 ----------------
sum(fst_sub_amt) as fst_sub_amt,
sum(  renew_user) as renew_unt,
sum(renew_amt) as renew_amt 

from (

--  内购的-------------  
  select a.dt,a.user_id, a.country_code,a.app_language,a.platform, a.user_type,   a.order_type,
    sum(a.pay_cnt)  pay_cnt ,sum(a.pay_amt) as pay_amt ,
0 as 1_sub_unt,-- 首订人数
0 as 2_sub_unt,-- 2订人数
0 as 3_sub_unt,-- 3订人数
0 as 4_sub_unt,-- 4订人数
0 as 5_sub_unt,-- 5订人数
0 as 6_sub_unt,-- 6订人数
0 as 7_sub_unt,-- 7订人数
0 as 8_sub_unt,-- 8订人数
0 as 9_sub_unt,-- 9订人数
0 as 10_sub_unt,-- 10订人数
0 as over_10_sub_unt,-- 大于10订人数
sum(re_pay_unt) as re_pay_unt, -- 退款人数 
  sum(re_pay_cnt) as re_pay_cnt, --  退款次数
  sum(re_pay_amt) as re_pay_amt,  -- 退款金额
   0 as 2_reten_unt,--  首订完,二次订阅人数
   0 as 3_reten_unt,  
   0 as 4_reten_unt,    
   0 as 5_reten_unt, 
   0 as 6_reten_unt,  
   0 as 7_reten_unt, 
   0 as 8_reten_unt,   
   0 as 9_reten_unt, 
   0 as 10_reten_unt,
   0 as over_10_reten_unt,
   -- 0305新增的指标---内购的 ------
count(distinct e.fst_inapp_user) as fst_inapp_unt,
sum(e.fst_inapp_amt) as fst_inapp_amt,
count(distinct g.continued_user ) as continued_unt,
sum(g.continued_amt) as continued_amt,
-- -----------订阅的 ----------------
0 as fst_sub_amt,
null as renew_user,
0 as renew_amt 
from (

--  内购的-------------  
  select a.dt,a.user_id, a.country_code,a.app_language,a.platform, if(a.reg_days=0,1,2) as user_type,   a.order_type,
  sum(a.pay_cnt)  pay_cnt ,sum(a.pay_amt) as pay_amt ,
 count(distinct if(a.order_status=5,a.user_id,null)) as re_pay_unt, -- 退款人数 
  sum(if(a.order_status=5,a.pay_cnt,0)) as re_pay_cnt, --  退款次数
  sum(if(a.order_status=5,a.pay_amt,0)) as re_pay_amt -- 退款金额
  from  dwm.dwm_trade_user_order_1d a 
   where a.dt='${date_var}'   and a.order_type in (3,4,5,6)  and a.order_status in (2 ,5)
--   and a.user_id=10959399
group by 1,2,3,4,5,6,7
) a 
 	left join 
fst_inapp  e -- 首次内购收入--- 
on a.dt=e.dt and a.user_id=e.fst_inapp_user  and  a.order_type=e.order_type
left join 	
continued_inapp g 	 -- 计算持续内购指标（当天有内购且非首次）
on a.dt=g.dt and a.user_id=g.continued_user  and  a.order_type=g.order_type
group by 1,2,3,4,5,6,7
union all 
-- -------订阅的------------------

  
    select  
  a.dt,a.user_id, a.country_code,a.app_language,a.platform, a.user_type,  a.order_type,
sum(a.pay_cnt          ) pay_cnt, -- 支付成功次数
sum(a.pay_amt         ) pay_amt, -- 支付收入 
sum(a.1_sub_unt       )        1_sub_unt, -- 首订人数 
sum(a.2_sub_unt       )        2_sub_unt, -- 2订人数
sum(a.3_sub_unt       )        3_sub_unt, -- 3订人数
sum(a.4_sub_unt       )        4_sub_unt, -- 4订人数
sum(a.5_sub_unt       )        5_sub_unt, -- 5订人数
sum(a.6_sub_unt       )        6_sub_unt, -- 6订人数
sum(a.7_sub_unt       )        7_sub_unt, -- 7订人数
sum(a.8_sub_unt       )        8_sub_unt, -- 8订人数
sum(a.9_sub_unt       )        9_sub_unt, -- 9订人数
sum(a.10_sub_unt      )        10_sub_unt, -- 10订人数
sum(a.over_10_sub_unt )        over_10_sub_unt, -- 大于10订人数
sum(a.re_sub_unt      )        re_sub_unt, -- 退款人数 
sum(a.re_sub_cnt      )        re_sub_cnt, -- 退款次数 
sum(a.re_pay_amt      )        re_pay_amt, -- 退款金额 
sum(  a.2_reten_unt )    2_reten_unt, -- 首订完,二次订阅人数
sum(  a.3_reten_unt  )   3_reten_unt, 
sum(  a.4_reten_unt  )   4_reten_unt, 
sum(  a.5_reten_unt  )   5_reten_unt, 
sum(  a.6_reten_unt  )   6_reten_unt, 
sum(  a.7_reten_unt  )   7_reten_unt, 
sum(  a.8_reten_unt  )   8_reten_unt, 
sum(  a.9_reten_unt  )   9_reten_unt, 
sum(  a.10_reten_unt )   10_reten_unt,
sum(  a.over_10_reten_unt) over_10_reten_unt,
null as fst_inapp_unt,
0 as fst_inapp_amt,
null as continued_unt,
0 as continued_amt,
-- -----------订阅的 ----------------
sum(d.fst_sub_amt) fst_sub_amt,
count(distinct f.renew_user) renew_user,
sum(f.renew_amt ) renew_amt
from (
  
  select  
  a.dt,a.user_id, a.country_code,a.app_language,a.platform, a.user_type,  a.order_type,
sum(a.pay_cnt          ) pay_cnt, -- 支付成功次数
sum(a.pay_amt         )  pay_amt, -- 支付收入 
sum(a.1_sub_unt       )        1_sub_unt, -- 首订人数 
sum(a.2_sub_unt       )        2_sub_unt, -- 2订人数
sum(a.3_sub_unt       )        3_sub_unt, -- 3订人数
sum(a.4_sub_unt       )        4_sub_unt, -- 4订人数
sum(a.5_sub_unt       )        5_sub_unt, -- 5订人数
sum(a.6_sub_unt       )        6_sub_unt, -- 6订人数
sum(a.7_sub_unt       )        7_sub_unt, -- 7订人数
sum(a.8_sub_unt       )        8_sub_unt, -- 8订人数
sum(a.9_sub_unt       )        9_sub_unt, -- 9订人数
sum(a.10_sub_unt      )        10_sub_unt, -- 10订人数
sum(a.over_10_sub_unt )        over_10_sub_unt, -- 大于10订人数
sum(a.re_pay_unt      )        re_sub_unt, -- 退款人数 
sum(a.re_pay_cnt      )        re_sub_cnt, -- 退款次数 
sum(a.re_pay_amt      )        re_pay_amt, -- 退款金额 
sum(  a.2_reten_unt )    2_reten_unt, -- 首订完,二次订阅人数
sum(  a.3_reten_unt  )   3_reten_unt, 
sum(  a.4_reten_unt  )   4_reten_unt, 
sum(  a.5_reten_unt  )   5_reten_unt, 
sum(  a.6_reten_unt  )   6_reten_unt, 
sum(  a.7_reten_unt  )   7_reten_unt, 
sum(  a.8_reten_unt  )   8_reten_unt, 
sum(  a.9_reten_unt  )   9_reten_unt, 
sum(  a.10_reten_unt )   10_reten_unt,
sum(  a.over_10_reten_unt) over_10_reten_unt
from ads.`ads_bi_audiences_third_pay_data_1d_mid` a 
where a.dt='${date_var}' 
group by 1,2,3,4,5,6,7
) a 

left join 
fst_sub  d  -- 首次订阅收入--- 
on a.dt=d.dt and a.user_id=d.fst_sub_user and  a.order_type=d.order_type
left join 
renew f   -- 计算续费指标（当天有订阅且非首次）
on a.dt=f.dt and a.user_id=f.renew_user   and  a.order_type=f.order_type
group by 1,2,3,4,5,6,7
) 
a 
 group by 1,2,3,4,5,6,7 
) 
 
 


select a.dt,b.audience_id, a.country_code,a.app_language,a.platform,a.user_type,a.order_type,
 count(distinct a.user_id) as pay_unt,sum(a.pay_cnt)  pay_cnt ,sum(a.pay_amt) as pay_amt ,
sum(1_sub_unt) as 1_sub_unt,-- 首订人数
sum(2_sub_unt) as 2_sub_unt,-- 2订人数
sum(3_sub_unt) as 3_sub_unt,-- 3订人数
sum(4_sub_unt) as 4_sub_unt,-- 4订人数
sum(5_sub_unt) as 5_sub_unt,-- 5订人数
sum(6_sub_unt) as 6_sub_unt,-- 6订人数
sum(7_sub_unt) as 7_sub_unt,-- 7订人数
sum(8_sub_unt) as 8_sub_unt,-- 8订人数
sum(9_sub_unt) as 9_sub_unt,-- 9订人数
sum(10_sub_unt) as 10_sub_unt,-- 10订人数
sum(over_10_sub_unt) as over_10_sub_unt,-- 大于10订人数
sum(re_pay_unt) as re_pay_unt,
sum(re_pay_cnt) as re_pay_cnt,
sum(re_pay_amt) as re_pay_amt,

-- 留存指标
sum(2_reten_unt) 2_reten_unt,                                    
sum(3_reten_unt) 3_reten_unt,  
sum(4_reten_unt) 4_reten_unt,    
sum(5_reten_unt) 5_reten_unt, 
sum(6_reten_unt) 6_reten_unt,  
sum(7_reten_unt) 7_reten_unt, 
sum(8_reten_unt) 8_reten_unt,   
sum(9_reten_unt) 9_reten_unt, 
sum(10_reten_unt)10_reten_unt,
sum(over_10_reten_unt)over_10_reten_unt,

-- --------新增的指标首次付费的 ---------
count(distinct c.fst_pay_user)  as fst_pay_unt,
sum(c.fst_pay_amt) as fst_pay_amt,
-- 内购的 ---------
sum(fst_inapp_unt) as fst_inapp_unt,
sum(fst_inapp_amt) as fst_inapp_amt,
sum(continued_unt ) as continued_unt,
sum(continued_amt) as continued_amt,
-- -----------订阅的 ----------------
sum(fst_sub_amt) as fst_sub_amt,
sum(renew_unt) as renew_unt,
sum(renew_amt) as renew_amt ,
now() as etl_tm 
from  order_data a 
  left join 
au b 
on a.dt=b.dt  and  a.user_id=b.user_id 
left join 
fst_pay c  -- 计算首次付费指标（当天首次任意收入）    
on a.dt=c.dt and a.user_id=c.fst_pay_user and  a.order_type=c.order_type and a.country_code=c.country_code and a.app_language=c.app_language and a.platform=c.platform
 -- where a.user_id=20480169
 group by 1,2,3,4,5,6,7

  
  
 