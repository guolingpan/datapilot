
insert overwrite  ads.ads_bi_pay_inapp_data_1d partition (${common_var})
with dim_user  as (
select a.dt as dt,
           user_id,
		   date(reg_tm) reg_tm,
        if(a.country_code is null or trim(a.country_code) = '', 'other', a.country_code) as country_code,
        ifnull(a.platform,0) as platform,
        case when a.platform=1 and split(a.os_version,'\.')[1] is not null then concat('Android',' ',split(a.os_version,'\.')[1])
             when a.platform=2 and split(a.os_version,'\.')[1] is not null then concat('iOS',' ',split(a.os_version,'\.')[1])
             else 'other' end as os_version,
        if(a.app_language is null or trim(a.app_language) = '', 'other', a.app_language) as app_language,
        if(a.app_version is null or trim(a.app_version) = '', 'other', a.app_version) as app_version,
        if(a.channel is null or trim(a.channel) = '', 'other', a.channel) as channel,
       --  case when (a.reg_days = 0) then 'D0' when (a.reg_days >= 1 and a.reg_days <= 7) then 'D1-D7' else 'D8+' end as user_type,
        if(a.short_play_code is null or trim(a.short_play_code) = '', 'other', a.short_play_code) as short_play_code,
        if(a.short_play_name is null or trim(a.short_play_name) = '', 'other', a.short_play_name) as short_play_name,
        if(a.campaign_id is null or trim(a.campaign_id) = '', 'other', a.campaign_id) as campaign_id,
        if(a.campaign_name is null or trim(a.campaign_name) = '', 'other', a.campaign_name) as campaign_name,
        if(a.optimizer_group_id is null or trim(a.optimizer_group_id) = '', -1, a.optimizer_group_id) as optimizer_set_id,
        if(a.optimizer_group_name is null or trim(a.optimizer_group_name) = '', 'other', a.optimizer_group_name) as optimizer_group_name,
        if(a.optimizer is null or trim(a.optimizer) = '', 'other', a.optimizer) as optimizer,
        if(a.invest is null or trim(a.invest) = '', 'other', a.invest) as invest
    from(
        select dt,coalesce(user_id,match_id) as user_id,datediff('${date_var}',reg_tm) as reg_days,reg_tm,country_code,platform,os_version,app_language,app_version,campaign_id,
               campaign_name,short_play_code,short_play_name,channel,invest,optimizer,optimizer_group_id,optimizer_group_name,
               row_number() over(partition by coalesce(user_id,match_id) order by dt) rn
        from ads.ads_wide_user_create_v3_1d
        where dt<='${date_var}'
    )a
    where rn =1
) ,


-- -------------内购+三方支付数据 ---------
 recharge   as (
select dt,user_id,
count(distinct if (dt=date(reg_tm) ,user_id,null)) as new_pay_unt, -- 当日新增内购人数
sum(pay_amt) as pay_amt ,
sum(pay_cnt) as pay_cnt,
sum(if(order_status=5,pay_cnt,0)) as refund_cnt, -- 退款数量
sum(if(order_status=5,pay_amt,0)) as refund_pay_amt, -- 退款金额
--  三方支付的-----
sum(if(order_type not in (1,2),pay_amt,0)) as third_pay_amt ,
sum(if(order_type not in (1,2),pay_cnt,0)) as third_pay_cnt,
sum(if(order_status=5 and order_type not in (1,2),pay_cnt,0)) as third_refund_cnt, -- 退款数量
sum(if(order_status=5 and order_type not in (1,2),pay_amt,0)) as third_refund_pay_amt -- 退款金额
from 
dwm.dwm_trade_user_order_1d
where dt>=date_add('${date_var}',-30) and  dt<='${date_var}'
and order_status in (2,5)
group by 1,2 

) ,
--  充值数据验证  
  -- select count(user_id),count(distinct user_id),sum(new_pay_unt),sum(pay_amt),sum(pay_cnt),sum(refund_cnt) from (

re_pay as (
-- ---------------内购+三方支付数据+复购计算 ------------------

select  a.dt,a.user_id,
sum(if(a.dt=b.dt,a.new_pay_unt,0)) as new_pay_unt, -- -- 当日新增内购人数
sum(if(a.dt=b.dt,a.pay_amt,0)) as pay_amt,         --  内购收入
sum(if(a.dt=b.dt,a.pay_cnt,0)) as pay_cnt,         --  内购订单数量
sum(if(a.dt=b.dt,a.refund_cnt,0)) as refund_cnt,   -- 
sum(if(a.dt=b.dt,a.refund_pay_amt,0)) as refund_pay_amt,  
sum(if(a.dt=b.dt,a.third_pay_amt,0)) as third_pay_amt, --  三方支付金额
sum(if(a.dt=b.dt,a.third_pay_cnt,0)) as third_pay_cnt,  -- 三方订单数
sum(if(a.dt=b.dt,a.third_refund_cnt,0)) as third_refund_cnt, -- 三方退款订单数
sum(if(a.dt=b.dt,a.third_refund_pay_amt,0)) as third_refund_pay_amt,-- 三方退款金额
count(distinct if(a.pay_cnt>=2 and a.dt=b.dt ,a.user_id,null)) as d0_repay_unt, --  当日复购
count(distinct if(b.dt=date_add(a.dt,1) ,b.user_id,null)) as    d1_repay_unt,   --  
count(distinct if(b.dt=date_add(a.dt,7) ,b.user_id,null)) as    d7_repay_unt,
count(distinct if(b.dt=date_add(a.dt,30) ,b.user_id,null)) as    d30_repay_unt
from 
recharge a 
left join 
( select dt,user_id 
from 
dwm.dwm_trade_user_order_1d
where dt>=date_add('${date_var}',-30)  and dt<=date_add('${date_var}',30) and  order_status in (2,5)
group by 1,2
) b on a.user_id=b.user_id  and b.dt>=a.dt and  b.dt<=date_add(a.dt,30)
group by 1,2

) 
-- a where dt='${date_var}'
-- 验证数据 
/*
select  
sum(pay_unt) pay_unt,
sum(a.new_pay_unt) new_pay_unt,
sum(a.pay_amt)  pay_amt,
sum(a.pay_cnt)  pay_cnt,
sum(a.refund_cnt) refund_cnt,
sum(a.refund_pay_amt) refund_pay_amt,
sum(a.third_pay_amt) third_pay_amt,
sum(a.third_pay_cnt) third_pay_cnt,
sum(a.third_refund_cnt) third_refund_cnt,
sum(a.third_refund_pay_amt) third_refund_pay_amt,
sum(a.d0_repay_unt) d0_repay_unt,
sum(a.d1_repay_unt) d1_repay_unt,
sum(a.d7_repay_unt) d7_repay_unt,
sum(a.d30_repay_unt) d30_repay_unt,
sum(a.reg_unt) as reg_unt,
sum(a.recharge_show_cnt) recharge_show_cnt,
sum(a.active_unt)  active_unt,--  交互活跃
sum(a.od_create_unt ) od_create_unt,--  创建订单人数
sum(a.od_fial_unt) od_fial_unt,--  创建订单失败人数
sum(a.od_cancel_unt) od_cancel_unt,--  创建订单取消人数 
sum(a.third_od_cnt)  third_od_cnt  -- 三方支付创建订单数 
from 
(  */
select a.dt,
b.country_code,b.platform,b.os_version,b.app_language,b.app_version,b.channel,
 case when (datediff(a.dt,date(b.reg_tm))=0) then 'D0' when (datediff(a.dt,date(b.reg_tm)) >= 1 and datediff(a.dt,date(b.reg_tm)) <= 7) then 'D1-D7' else 'D8+' end as user_type,
b.short_play_code,b.short_play_name, b.campaign_id,b.campaign_name,b.optimizer_set_id,b.optimizer_group_name,b.optimizer,b.invest,
count(distinct  a.pay_unt)  as pay_unt,
sum(a.new_pay_unt) new_pay_unt,
sum(a.pay_amt)  pay_amt,
sum(a.pay_cnt)  pay_cnt,
sum(a.refund_cnt) refund_cnt,
sum(a.refund_pay_amt) refund_pay_amt,
sum(a.third_pay_amt) third_pay_amt,
sum(a.third_pay_cnt) third_pay_cnt,
sum(a.third_refund_cnt) third_refund_cnt,
sum(a.third_refund_pay_amt) third_refund_pay_amt,
sum(a.d0_repay_unt) d0_repay_unt,
sum(a.d1_repay_unt) d1_repay_unt,
sum(a.d7_repay_unt) d7_repay_unt,
sum(a.d30_repay_unt) d30_repay_unt,
sum(a.reg_unt) as reg_unt,
sum(a.recharge_show_cnt) recharge_show_cnt,
sum(a.active_unt)  active_unt,--  交互活跃
sum(a.od_create_unt ) od_create_unt,--  创建订单人数
sum(a.od_fial_unt) od_fial_unt,--  创建订单失败人数
sum(a.od_cancel_unt) od_cancel_unt,--  创建订单取消人数 
sum(a.third_od_cnt)  third_od_cnt , -- 三方支付创建订单数 
now() as etl_tm
 from (
 select 
  coalesce(pay.dt,w.dt) as dt,
  coalesce(pay.user_id,w.user_id) as user_id, 
  max(pay.user_id)  as                pay_unt ,-- 计算内购人数
 sum(pay.new_pay_unt)                 new_pay_unt,
 sum(pay.pay_amt)                     pay_amt,
 sum(pay.pay_cnt)                     pay_cnt,
 sum(pay.refund_cnt)                  refund_cnt,
 sum(pay.refund_pay_amt)              refund_pay_amt,
 sum(pay.third_pay_amt)               third_pay_amt,
 sum(pay.third_pay_cnt)               third_pay_cnt,
 sum(pay.third_refund_cnt)            third_refund_cnt,
 sum(pay.third_refund_pay_amt)        third_refund_pay_amt,
 sum(pay.d0_repay_unt)                d0_repay_unt,
 sum(pay.d1_repay_unt)                d1_repay_unt,
 sum(pay.d7_repay_unt)                d7_repay_unt,
 sum(pay.d30_repay_unt)               d30_repay_unt,
 sum(w.reg_unt) as reg_unt,
 sum(w.recharge_show_cnt)         recharge_show_cnt,
 sum(w.active_unt) as active_unt ,--  交互活跃
 sum(w.od_create_unt) as od_create_unt ,--  创建订单人数
 sum(w.od_fial_unt) as od_fial_unt ,--  创建订单失败人数
 sum(w.od_cancel_unt) as od_cancel_unt ,--  创建订单取消人数 
 sum(w.third_od_cnt) as third_od_cnt   -- 三方支付创建订单数
  from (
select  dt,user_id,
 new_pay_unt,
 pay_amt,
 pay_cnt,
 refund_cnt,
 refund_pay_amt,
 third_pay_amt,
 third_pay_cnt,
 third_refund_cnt,
 third_refund_pay_amt,
 d0_repay_unt, --  当日复购
 d1_repay_unt,   --  
 d7_repay_unt,
 d30_repay_unt
from re_pay  
) pay 
full join 
(
select dt,user_id,
sum(if(tps=7,cnt,0)) as reg_unt,
 sum(if(tps=1,cnt,0)) as recharge_show_cnt,
 sum(if(tps=2,cnt,0)) as active_unt ,--  交互活跃
 sum(if(tps=3,cnt,0)) as od_create_unt ,--  创建订单人数
 sum(if(tps=4,cnt,0)) as od_fial_unt ,--  创建订单失败人数
 sum(if(tps=5,cnt,0)) as od_cancel_unt ,--  创建订单取消人数 
 sum(if(tps=6,cnt,0)) as third_od_cnt   -- 三方支付创建订单数
from (
select dt,user_id,count(1) as cnt ,1 as tps --  进入付款次数
from dwm.dwm_trade_user_recharge_show_1d 
where dt>=date_add('${date_var}',-30) and  dt<='${date_var}' and event_name='recharge_show'
 group by 1,2
 union all 
--   交互日活
select dt,user_id,count(distinct user_id) as cnt,2 as tps -- 交互日活
from dwm.dwm_user_wide_active_1d
where dt>=date_add('${date_var}',-30) and  dt<='${date_var}' and event_name in ('interactive','app_start','app_launch')
group by 1,2 
 union all
 --  创建订单user ----------
select dt,  user_id,count(distinct user_id) as cnt ,3 as tps  --  创建订单人数
from dwm.`dwm_trade_wide_order_create_info_1d` 
where dt>=date_add('${date_var}',-30) and  dt<='${date_var}' and order_create_cnt>0 and sort ='inapp'
-- and user_id=12372852
group by 1,2
 union all
 --  订单创建失败user ----------  
select dt, user_id  ,count(distinct user_id) as cnt,4 as tps  --  创建订单失败人数
from dwm.`dwm_trade_wide_order_create_info_1d` 
where dt>=date_add('${date_var}',-30) and  dt<='${date_var}' and order_create_fail_cnt >0 and sort ='inapp'
group by 1,2
 union all
 --  订单创建取消user ----------
select dt, user_id   ,count(distinct user_id) as cnt,5 as tps  --  创建订单取消人数
from dwm.`dwm_trade_wide_order_create_info_1d` 
where dt>=date_add('${date_var}',-30) and  dt<='${date_var}' and order_create_cancel_cnt >0  and sort ='inapp'
group by 1,2
 union all
 -- 三方支付 创建订单数量 ----------
select dt,  user_id,count(1) as cnt,6 as tps --  三方支付创建订单数
from dwm.`dwm_trade_wide_order_create_info_1d` 
where dt>=date_add('${date_var}',-30) and  dt<='${date_var}' and order_create_cnt>0 and sort = 'tripartite'
-- and user_id=12372852
group by 1,2 
union all 
select dt,user_id,count(1) as cnt, 7 as tps --  注册时间用户
from dim.dim_user_account_view where dt>=date_add('${date_var}',-30) and  dt<='${date_var}'
group by 1,2 
) h group by 1,2 
) w
on pay.dt=w.dt and pay.user_id=w.user_id 
group by 1,2 
)  a 
left join 
dim_user  b 
on a.user_id =b.user_id 
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16
 



/* 支付数据验证

select count(distinct user_id),
count(distinct if(dt=date(reg_tm) ,user_id,null)) ,
sum(pay_amt),sum(pay_cnt),
count(if(order_status=5,1,null))
from 
dwm.dwm_trade_user_order_1d
where  dt='${date_var}' and 
order_status in (2,5)-- and user_id in (10343077)




-- --------验证当日复购的 ------
select count(1) from (
select user_id,count(1)
from 
dwm.dwm_trade_user_order_1d
where  dt='${date_var}' and 
order_status in (2,5) -- and user_id in (10343069)
group by 1
having  count(1)>1
) a 


select  count(distinct user_id) from 
dwm.dwm_trade_user_order_1d
where  dt='2025-06-22' and 
order_status in (2,5) 
and user_id in 
(select  user_id
from 
dwm.dwm_trade_user_order_1d
where  dt='${date_var}' and 
order_status in (2,5) -- and user_id in (10343069)
group by 1
)

select sum(cnt) from (
select dt,user_id,count(1) as cnt ,1 as tps --  进入付款次数
from dwm.dwm_trade_user_recharge_show_1d 
where dt='${date_var}' and event_name='recharge_show'
group by 1,2
) v 


select dt,count(distinct user_id) as cnt -- 交互日活
from dwm.dwm_user_wide_active_1d
where dt='${date_var}' and event_name in ('interactive','app_start','app_launch')
group by 1


select dt,  count(distinct user_id) as cnt   --  创建订单人数
from dwm.`dwm_trade_wide_order_create_info_1d` 
where dt='${date_var}' and order_create_cnt>0 and sort ='inapp' 
group by 1 


select dt,count(distinct user_id) as cnt --  创建订单失败人数
from dwm.`dwm_trade_wide_order_create_info_1d` 
where dt='${date_var}'and order_create_fail_cnt >0 and sort ='inapp'
group by 1

 -- 18号开始才有数据
select dt,count(distinct user_id) as cnt  --  创建订单取消人数
from dwm.`dwm_trade_wide_order_create_info_1d` 
where dt='${date_var}'and order_create_cancel_cnt >0  and sort ='inapp'
group by 1

*/