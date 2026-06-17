

insert overwrite ads.ads_bs_income_reg_day_report_v2 PARTITION(dt='${date_var}')
--   获取埋点广告事件收入
  --   获取埋点广告事件收入
with ad_amt_data as 
( 
  select     a.dt,
			 a.ad_unit_id,
			 -- a.short_play_code,
			 a.reg_tm,
			 b.country_code ,
			-- b.platform,
			 c.campaign_id,
             sum(a.ecpm)  as ad_amt,
			 count( distinct a.user_id) as ad_unt,
			 sum(if(a.dt=date(a.reg_tm) ,a.ecpm,0)) as ad_new_amt,
			 count( distinct if(a.dt=date(a.reg_tm) ,a.user_id,null)) as ad_new_unt
	 from dwm.dwm_ad_user_ad_revenue_1d a 
			inner join  -- 账户表 -- 
			dim.dim_user_account_view b 
			on a.user_id =b.user_id 
			left join --  ad_match 表 --- 
	(	select user_id,campaign_id  
      from dwd.dwd_ad_bs_ad_match_view  where is_stat_report = 1 -- =1 只保证只会有一条数据 
        group by 1 ,2 ) c 
		on a.user_id=c.user_id 
     where a.dt = '${date_var}'  and a.ecpm>0
	 group by 1,2,3,4 ,5
) ,

--   ------------------------1.修正前后的广告收入 --------------------------------
 fix_ad_data as (
select dt,
ifnull(campaign_id,'') as campaign_id,
ifnull(country_code,'') as country_code,
ifnull(date(reg_tm),'') as reg_date,
       sum(ad_amt) all_ad_income,
	 --  sum( ad_unt)  user_ad_count ,
	--   sum( ad_new_amt) new_ad_income,
	--   sum( ad_new_unt) new_user_ad_count ,
	   sum(fix_ad_amt) all_ad_income_fix
	 --  sum(fix_ad_new_amt) new_ad_income_fix
 from (
select 
ad.dt,ad.ad_unit_id,ad.country_code,ad.reg_tm,
ad.campaign_id,
             ad.ad_amt,  -- 广告收入  
			 ad.ad_unt, -- 广告人数
			 ad.ad_new_amt, -- 当日新增用户广告收入
			 ad.ad_new_unt  , --  当日新增用户广告人数
		    ad.ad_amt*COALESCE(fix.rate,1) as fix_ad_amt, -- 修正的广告收入
            ad.ad_new_amt*COALESCE(fix.rate,1) as fix_ad_new_amt	--  修正的新增用户广告收入 
from   
ad_amt_data ad 
left  join  
dim.dim_admob_amt_fix_rate_info fix 
on  ad.dt=fix.dt and ad.ad_unit_id=fix.ad_unit and ad.country_code=fix.country_code
) v group by 1,2,3 ,4 
) ,



/* 验证数据 
select 
 dt,
        sum(all_ad_income) all_ad_income,
	 --  sum(user_ad_count) user_ad_count ,
	 --  sum( new_ad_income) new_ad_income,
	 --  sum(new_user_ad_count) new_user_ad_count ,
	   sum(all_ad_income_fix) all_ad_income_fix
	 --    sum(new_ad_income_fix) new_ad_income_fix
 from    dwd.dwd_reg_ad_revenue_1d where dt ='2025-04-23'
 group by 1
*/


-- ====================2.内购加订阅的 iap收入 ===========================
pay_amt as (
select   a.dt,
         ifnull(date(b.create_time),'') as reg_date,
         ifnull(c.campaign_id,'')  as campaign_id,
         ifnull(b.country_code,'') as country_code ,
         sum(a.dollar) as all_pay, -- 总支付金额
         sum(a.order_dollar) as all_order, -- 总内购金额
         sum(a.subscription_dollar) as all_subscription, -- 总订阅金额
        -- sum(case when a.dt=b.dt then a.dollar else 0 end) as new_user_pay, -- 新用户支付金额
        -- sum(case when a.dt=b.dt then a.order_dollar else 0 end) as new_user_order, -- 新用户充值金额
        -- sum(case when a.dt=b.dt then a.subscription_dollar else 0 end) as new_user_subscription, -- 新用户订阅金额
        -- count(distinct a.user_id) as pay_user_count, -- 支付用户数
        -- count(distinct a.order_user_id) as order_user_count, -- 内购充值人数
        -- count(distinct a.subscription_user_id) as subscription_user_count, -- 订阅用户人数
        -- count(distinct case when a.dt=b.dt then a.user_id else null end)  as new_user_pay_count, -- 支付新用户数
        -- count(distinct case when a.dt=b.dt then a.order_user_id else null end)  as new_user_order_count, -- 内购新用户数
        -- count(distinct case when a.dt=b.dt then a.subscription_user_id else null end)  as new_user_subscription_count, -- 订阅新用户数
         sum(a.subscription_net) as all_subscription_net, -- 扣通道费后总订阅金额
		 sum(a.pay_net_amt) as pay_net_amt -- 扣通道费后内购金额
        -- sum(case when a.dt=b.dt then a.subscription_net else 0 end) as new_user_subscription_net -- 扣通道费后新用户订阅金额
from 
( -- ------------内购数据--------------
 select user_id, pay_amt as  dollar ,dt, pay_amt as order_dollar, user_id as order_user_id,0 as subscription_dollar, null as subscription_user_id,
                     0 as subscription_net,pay_net_amt
from dwm.dwm_trade_user_order_1d
 where  dt= '${date_var}' and order_status in (2 ,5) 
union  all -- -----------订阅数据 ----------------------
 select user_id,pay_amt as dollar , dt,0 as order_dollar, null as order_user_id,pay_amt as subscription_dollar, user_id as subscription_user_id,
                     pay_net_amt as subscription_net,0 as pay_net_amt
from dwm.dwm_trade_user_subscribe_1d
     where dt= '${date_var}' and  status in (1,2,5)   
	 ) a 
left join -- 账户表 ---- 
dim.dim_user_account_view b 
on a.user_id=b.user_id 
left join 
--  ad_match 表 --- 
(select user_id,campaign_id  
  from dwd.dwd_ad_bs_ad_match_view  
  where is_stat_report = 1 -- =1 只保证只会有一条数据 
        group by 1 ,2 ) c
on a.user_id=c.user_id 
left anti join --  过滤掉黑名单用户 
dim.dim_white_device_view d   on d.device_code = b.device_code OR d.user_id = b.user_id		
group by 1,2,3 ,4 
) 

select      ifnull(coalesce(a.reg_date,b.reg_date),''),
            ifnull(coalesce(a.dt,b.dt),''),
            ifnull(coalesce(a.country_code,b.country_code),''),
            ifnull(coalesce(a.campaign_id,b.campaign_id),''),
            ifnull(sum(all_pay),0)+ifnull(sum(all_ad_income),0) as all_income,
            sum(all_pay),
            sum(all_ad_income),
            coalesce(datediff(a.dt,a.reg_date),datediff(b.dt,b.reg_date)),
            now(),
            now(),
            sum(all_order),
            sum(all_subscription),
            sum(all_subscription_net),
            ifnull(sum(all_pay),0)+ifnull(sum(all_ad_income_fix),0) as all_income_fix,
            sum(all_ad_income_fix),
			 sum(pay_net_amt)
from fix_ad_data a 
full join 
pay_amt b 
on a.dt=b.dt and a.reg_date=b.reg_date and a.campaign_id = b.campaign_id and a.country_code = b.country_code
group by 1 ,2,3,4,8


