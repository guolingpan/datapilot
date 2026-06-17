--  1.投放广告小时表 dwm_ad_advert_place_cost_1h
--  2.落地页广告点击小时表 dwm_ad_click_ad_lp_1h
--  3.dim_short_play_id_info 获取 fst_language_code 字段





insert overwrite ads.ads_bs_day_report_v3_test partition (dt='${date_var}')

-- 一天中一个用户会有多条归因记录，都保留着-------------------
 with  ad_amtch as (
select dt,0 as hours,
     user_id,campaign_id,
    cp_channel as channel ,
    cp_short_play_id as short_play_id,
    cp_invest as invest ,
    cp_campaign_name as campaign_name,
    cp_account_id as account_id,
    cp_optimizer as optimizer
     --  row_number()over(partition by dt,user_id order by create_time ) as rank_asc
from
 dwd.dwd_ad_bs_ad_match_view
where dt='${date_var}'  and is_valid_report_v3 = 1 -- 注意条件，v3的规则
and  campaign_id is not null and campaign_id !=''
)

,new_user as
( -- --------------- 2. 第二部分 ， 归因为主表，且归因日期来算的新增用户和自然用户 -------------------
-- 归因用户---

select a.dt, 0 as hours,
   ifnull( b.country_code,'') as country_code,
	a.campaign_id,
	b.platform,
	a.channel ,
    a.short_play_id,
    a.invest,
    a.campaign_name ,
    a.account_id ,
    a.optimizer,
	bitmap_agg(a.user_id ) as new_user_count,
	count(distinct a.user_id) as new_reg_unt
from  ad_amtch a
inner join
dim.dim_user_account_view b
on a.user_id=b.user_id
group by 1,2,3,4,5,6,7,8,9,10,11
union all
--  自然用户
select a.dt, 0 as hours,
    a.country_code,
	'' as campaign_id,
	a.platform,
	'' as channel ,
    '' as short_play_id,
    '' as invest,
    '' as campaign_name ,
    '' as account_id ,
    '' as optimizer,
	bitmap_agg(a.user_id ) as new_user_count,
	count(distinct a.user_id) as new_reg_unt
from dim.dim_user_account_view a
 left  join
   ad_amtch b -- dwd.dwd_ad_bs_ad_match_view b
 on b.user_id = a.user_id  and b.dt<='${date_var}'
where a.dt='${date_var}' and  b.campaign_id is null
group by 1,2,3,4,5,6,7,8,9,10,11

)
,
pay_date as ( -- ------------3.第三部分，充值数据 ------------------------


  select a.dt,
       0 as hours,
      b.country_code,
    a.campaign_id,
    a.platform,
--   投放信息主要通过充值表的 campaign_id取关联维度表获取才是准确的------
   e.channel ,
   e.short_play_id,
   e.invest,
   e.campaign_name ,
   e.account_id ,
   e.optimizer,
	-- ---------------内购的指标 --------------------
	 bitmap_agg(case when (a.dt=b.dt or c.dt is not null) and a.status in (2,5) and a.tps=1 then a.user_id end) as new_user_order_count,
    sum(case when (a.dt=b.dt or c.dt is not null) and a.status in (2,5)  and a.tps=1 then a.dollar end) as new_order_income,
		-- 2025-07-31 新增字段：当日内购收入--
	 sum(case when  a.status in (2,5)  and a.tps=1 then a.dollar end) as in_app_amt, --  内购收入

	-- ---------------订阅的指标 --------------------
	bitmap_agg(case when (a.dt=b.dt or c.dt is not null) and  a.status in (1,2,5) and a.tps=2 then a.user_id end) as new_user_subscription_count,
    bitmap_agg(case when (a.dt=b.dt or c.dt is not null) and a.status in (5) and  a.tps=2 then a.user_id end) as new_user_subscription_refund_count,
    sum(case when  (a.dt=b.dt or c.dt is not null) and  a.status in (1,2,5) and a.tps=2 then a.dollar end) as new_subscription_income,
	-- 2025-07-31 新增字段： 当日订阅收入
	sum(case when   a.status in (1,2,5) and a.tps=2 then a.dollar end) as sub_amt, -- 订阅收入
	--  总收入
	bitmap_agg( if((a.dt=b.dt or c.dt is not null)  and status !=4 ,a.user_id,'')) as new_user_pay_count,
    sum(if( (a.dt=b.dt or c.dt is not null) and a.status !=4 ,a.pay_cnt,0)) as new_pay_cns,
    sum(if((a.dt=b.dt or c.dt is not null)  and status !=4, a.dollar,0) )as new_pay_income,

--  1118 新增字段非去重的 ---------
    count(distinct if((a.dt=b.dt or c.dt is not null)  and status !=4,a.user_id,null)) as new_pay_unt , --  充值人数,
	count(distinct case when (a.dt=b.dt or c.dt is not null) and a.status in (2,5) and a.tps=1 then a.user_id end) as new_iap_unt , --  内购人数,
	count(distinct case when (a.dt=b.dt or c.dt is not null) and  a.status in (1,2,5) and a.tps=2 then a.user_id end) as new_sub_unt ,-- 订阅人数
	count(distinct case when (a.dt=b.dt or c.dt is not null) and a.status in (5) and  a.tps=2 then a.user_id end) as new_refund_sub_unt ,-- 订阅退订用户
	sum(if( a.status !=4 ,a.pay_cnt,0)) as pay_cnt --  充值次数

from (
  -- --------------内购 + 订阅的数据 合并一起

	select  dt,user_id,pay_amt as dollar,if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,platform,
	order_status as status ,1 as tps -- 内购充值
	from  dwm.dwm_trade_user_order_1d
	where dt= '${date_var}' and order_status in (2,5)
    union all
    select dt,user_id,pay_amt as dollar,if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,platform,
	status ,2 as tps -- 订阅
	from  dwm.dwm_trade_user_subscribe_1d
    where dt = '${date_var}' and status in (1,2,4,5)
)  a
left join
dim.dim_user_account_view b -- -----当日新增的 --------------
on a.user_id=b.user_id
left join
-- ------归因表去重处理,仅用来判断当天是否是归因用户  -------
(select  user_id,dt from  ad_amtch  group by 1,2 ) c
on a.user_id=c.user_id
left join -- 获取归因信息 ---------------
dim.dim_mg_campaign_info_view e
on a.campaign_id=e.campaign_id
  left  join dim.dim_white_device_view d on (d.device_code = b.device_code   or   d.user_id = b.user_id)
        where d.device_code is null  and  d.user_id is null
group by 1,2,3,4,5,6,7,8,9,10,11


) ,



ad_amt  as (

    select  ad.dt,0 as hours,
        acc.country_code, --  维度选取与 ads_bs_day_report_v3 保持一致
	    ad.campaign_id,
	    ad.platform,   --  维度选取与 ads_bs_day_report_v3 保持一致
        d.channel ,
        d.short_play_id ,
        d.invest ,
        d.campaign_name ,
        d.account_id ,
        d.optimizer ,
      sum(if(ad.reg_tm = ad.dt or adm.dt = ad.dt, ifnull(ad.ecpm * fix.rate,ad.ecpm),0)) as new_ad_income,
      -- 2025-07-31 新增字段：  当日广告收入
	  sum(ifnull(ad.ecpm * fix.rate,ad.ecpm)) as ad_amt --  当日广告收入
    from (
 select     dt,user_id,ad_unit_id,ecpm,date(reg_tm) as reg_tm,campaign_id,country_code,platform
           from  dwm.dwm_ad_user_ad_revenue_1d
           where dt = '${date_var}' and ecpm > 0
                ) ad
               left join  dim.dim_user_account_view acc
               on ad.user_id = acc.user_id
               left join
           -- ------归因表去重处理,仅用来判断当天是否是归因用户  -------
                (select  user_id,dt from  ad_amtch  group by 1,2 ) adm
		       on ad.user_id=adm.user_id
               left join dim.dim_admob_amt_fix_rate_info fix
               on  ad.dt = fix.dt and  ifnull(ad.country_code,'') = ifnull(fix.country_code,'') and ad.ad_unit_id = fix.ad_unit
			   left join -- 获取归因信息 ---------------
          dim.dim_mg_campaign_info_view d
           on ad.campaign_id=d.campaign_id

group by 1,2,3,4,5,6,7,8,9,10,11

)

-- -----新增dau字段 -----------------
  ,bitmap_dau as (
  select  a.dt,0 as hours,
        a.country_code,
	    b.campaign_id,
	    a.platform,
        b.channel ,
        b.short_play_id ,
        b.invest ,
        b.campaign_name ,
        b.account_id ,
        b.optimizer ,
        bitmap_agg(a.user_id) as dau,
		count(distinct a.user_id) as active_unt
from

(  select
    dt,platform,country_code,user_id
    from dwm.dwm_user_wide_active_1d
    where  dt = '${date_var}'
	) a
  left join (
    select au.dt,au.user_id,au.match_id,au.campaign_id,au.campaign_name,au.channel,c.short_play_id,au.optimizer,au.invest,au.account_id
    from ads.ads_wide_user_create_v3_1d au
	left join
dim.dim_short_play_id_info c
on au.short_play_code=c.short_play_code
    where dt <= '${date_var}'
    qualify row_number() over( partition by coalesce(user_id,match_id) order by dt desc) = 1
  )  b
  on a.user_id =  ifnull(b.user_id,b.match_id)
  group by 1,2,3,4,5,6,7,8,9,10,11
  )



--  新增字段
select
    b.dt,
    b.hours,
    md5(concat_ws('-',b.country_code, b.campaign_id,b.platform,b.channel ,c.fst_language_code,c.short_play_code,
                  b.invest  ,b.campaign_name  ,b.account_id  ,b.optimizer,d.optimizer_group_id )) as md5_key,
    b.country_code,
    b.campaign_id,
    b.platform,
    b.channel,
    c.fst_language_code as language_code,
    c.short_play_code as short_play_id,
    b.invest,
    b.campaign_name,
    b.account_id,
    b.optimizer,
    d.optimizer_group_id,
    b.new_user_count,
    b.new_reg_unt,
    b.new_all_income,
    b.spend,
    b.new_user_pay_count,
    b.new_user_order_count,
    b.new_user_subscription_count,
    b.new_user_subscription_refund_count,
    b.new_pay_cns,
    b.new_pay_income,
    b.new_order_income,
    b.new_subscription_income,
    b.new_ad_income,
    b.impressions,
    b.clicks,
    b.pv,
    b.button_clicks,
    b.spend_net
    --  新增字段
        ,b.in_app_amt,
    b.sub_amt,
    b.ad_amt,
    b.dau,
    b.active_unt,
    b.new_pay_unt  ,
    b.new_iap_unt   ,
    b.new_sub_unt  ,
    b.new_refund_sub_unt ,
    b.pay_cnt

from (
         select
             coalesce(a1.dt,a2.dt,a3.dt,a4.dt,a5.dt,a6.dt) dt,
             0 as hours,
             ifnull(coalesce(a1.country_code,a2.country_code,a3.country_code,a4.country_code,a5.country_code,a6.country_code),'') country_code,
             ifnull(coalesce(a1.campaign_id,a2.campaign_id,a3.campaign_id,a4.campaign_id,a5.campaign_id,a6.campaign_id),'') campaign_id,
             ifnull(coalesce(a1.platform,a2.platform,a3.platform,a4.platform,a5.platform,a6.platform),'') platform,
             ifnull(coalesce(a1.channel,a2.channel,a3.channel,a4.channel,a5.channel,a6.channel),'') channel,
             ifnull(coalesce(a1.short_play_id,a2.short_play_id,a3.short_play_id,a4.short_play_id,a5.short_play_id,a6.short_play_id),'') short_play_id,
             ifnull(coalesce(a1.invest,a2.invest,a3.invest,a4.invest,a5.invest,a6.invest),'') invest,
             ifnull(coalesce(a1.campaign_name,a2.campaign_name,a3.campaign_name,a4.campaign_name,a5.campaign_name,a6.campaign_name),'') campaign_name,
             ifnull(coalesce(a1.account_id,a2.account_id,a3.account_id,a4.account_id,a5.account_id,a6.account_id),'') account_id,
             ifnull(coalesce(a1.optimizer,a2.optimizer,a3.optimizer,a4.optimizer,a5.optimizer,a6.optimizer),'') optimizer,
             bitmap_union(a2.new_user_count) new_user_count,
             sum(a2.new_reg_unt) as new_reg_unt,
             (ifnull(sum(a3.new_pay_income),0)+ifnull(sum(a4.new_ad_income),0)) as new_all_income,
             sum(a1.cost_amt) AS spend,
             bitmap_union(a3.new_user_pay_count) new_user_pay_count,
             bitmap_union(a3.new_user_order_count) new_user_order_count,
             bitmap_union(a3.new_user_subscription_count) new_user_subscription_count,
             bitmap_union(a3.new_user_subscription_refund_count) new_user_subscription_refund_count,
             sum(a3.new_pay_cns) new_pay_cns,
             sum(a3.new_pay_income) new_pay_income,
             sum(a3.new_order_income) new_order_income,
             sum(a3.new_subscription_income) new_subscription_income,
             sum(a4.new_ad_income) new_ad_income,
             sum(a1.impress_cnt) AS impressions,
             sum(a1.click_cnt) AS clicks,
             sum(a5.pv_cnt) as pv ,
             sum(a5.click_cnt) as button_clicks,
             sum(a1.cost_net_amt) as spend_net ,
             -- 新增的字段
             sum(a3.in_app_amt) in_app_amt,
             sum(a3.sub_amt) sub_amt,
             sum(a4.ad_amt) ad_amt,
             bitmap_union(a6.dau) as dau,
             sum(a6.active_unt) as active_unt,
             sum(a3.new_pay_unt) new_pay_unt , --  ,
             sum(a3.new_iap_unt) new_iap_unt  ,
             sum(a3.new_sub_unt) new_sub_unt ,--
             sum(a3.new_refund_sub_unt ) new_refund_sub_unt,--
             sum(a3.pay_cnt)  pay_cnt
         from
             (select dt,
                     0 hours,
                     country_code,
                     campaign_id,
                     if(platform in (-1,1),1,2) as platform,
                     channel,
                     short_play_id,
                     invest,
                     campaign_name,
                     account_id,
                     optimizer,
                     sum(cost_amt) as cost_amt ,sum(impress_cnt) as impress_cnt ,sum(click_cnt) as click_cnt,sum(cost_net_amt) as cost_net_amt
              from
                  dwm.dwm_ad_advert_place_cost_1d
              where dt='${date_var}'  group by 1,2,3,4,5,6,7,8,9,10,11
             ) a1 --  此表的 hours 小时是 1-24的
                 full join
             new_user  a2
             on a1.dt=a2.dt and a1.hours=a2.hours and a1.country_code=a2.country_code and a1.campaign_id=a2.campaign_id and a1.platform=a2.platform
                 and a1.channel=a2.channel and a1.short_play_id=a2.short_play_id and a1.invest=a2.invest  and a1.campaign_name=a2.campaign_name
                 and a1.account_id=a2.account_id  and a1.optimizer =a2.optimizer
                 full join
             pay_date  a3
             on  a1.dt=a3.dt and a1.hours=a3.hours and a1.country_code=a3.country_code and a1.campaign_id=a3.campaign_id and a1.platform=a3.platform
                 and a1.channel=a3.channel and a1.short_play_id=a3.short_play_id and a1.invest=a3.invest  and a1.campaign_name=a3.campaign_name
                 and a1.account_id=a3.account_id  and a1.optimizer =a3.optimizer
                 full join
             ad_amt a4
             on a1.dt=a4.dt and a1.hours=a4.hours and a1.country_code=a4.country_code and a1.campaign_id=a4.campaign_id and a1.platform=a4.platform
                 and a1.channel=a4.channel and a1.short_play_id=a4.short_play_id and a1.invest=a4.invest  and a1.campaign_name=a4.campaign_name
                 and a1.account_id=a4.account_id  and a1.optimizer =a4.optimizer
                 full join
             (select dt,
                     0 as hours,
                     country_code,
                     campaign_id,
                     platform,
                     channel,
                     short_play_id,
                     invest,
                     campaign_name,
                     account_id,
                     optimizer,
                     sum(pv_cnt) as pv_cnt ,sum(click_cnt) as click_cnt
              from dwm.dwm_ad_click_ad_lp_1h
              where dt='${date_var}' group by 1,2,3,4,5,6,7,8,9,10,11
             )a5
             on a1.dt=a5.dt and a1.hours=a5.hours and a1.country_code=a5.country_code and a1.campaign_id=a5.campaign_id and a1.platform=a5.platform
                 and a1.channel=a5.channel and a1.short_play_id=a5.short_play_id and a1.invest=a5.invest  and a1.campaign_name=a5.campaign_name
                 and a1.account_id=a5.account_id  and a1.optimizer =a5.optimizer
-- ---新增dau字段

                 full join
             bitmap_dau a6
             on a1.dt=a6.dt and a1.hours=a6.hours and a1.country_code=a6.country_code and a1.campaign_id=a6.campaign_id and a1.platform=a6.platform
                 and a1.channel=a6.channel and a1.short_play_id=a6.short_play_id and a1.invest=a6.invest  and a1.campaign_name=a6.campaign_name
                 and a1.account_id=a6.account_id  and a1.optimizer =a6.optimizer


         group by 1,2,3,4,5,6,7,8,9,10,11
     ) b
         left join
     dim.dim_short_play_id_info c
     on b.short_play_id=c.short_play_id
         left join --  获取优化师分组ID------
    (select optimizer_short_name,optimizer_group_id  from dim.dim_mg_optimizer_view where  del_flag=0
                                                                                      and optimizer_short_name is not null and optimizer_short_name !=''  ) d
                   on b.optimizer=d.optimizer_short_name











/* 验证数据





-- =================验证数据 =====================
--   投放的数据  impressions clicks 两个指标有问题
     select sum(cost_amt),
	   sum(a1.impress_cnt) AS impressions,
	   sum(a1.click_cnt) AS clicks,
	   sum(a1.cost_net_amt) as spend_net
from
dwm.dwm_ad_advert_place_cost_1h a1 --  此表的 hours 小时是 1-24的
where dt='2025-05-05'



select  sum(spend) spend,
	   sum(a1.impressions) AS impressions,
	   sum(a1.clicks) AS clicks,
	   sum(a1.spend_net) as spend_net
from

 ads.ads_ad_perspective_v4_new a1
 where dt='2025-06-05'


-- -------------------新增归因人数也对的上 --------------------
with  ad_amtch as (
select dt,hours,user_id,campaign_id ,
	channel ,
    short_play_id,
    invest,
    campaign_name ,
    account_id ,
    optimizer
from (
select dt,hour(create_time)+1 as hours,user_id,campaign_id,
    cp_channel as channel ,
    cp_short_play_id as short_play_id,
    cp_invest as invest ,
    cp_campaign_name as campaign_name,
    cp_account_id as account_id,
    cp_optimizer as optimizer,
       row_number()over(partition by dt,user_id order by create_time ) as rank_asc
from
 dwd.dwd_ad_bs_ad_match_view
where dt='2025-05-05'  and is_valid_report_v3 = 1 -- 注意条件，v3的规则
)  a
where rank_asc=1 -- 按天的 取归因首条
)

 select count(distinct new_user_count) from (
  -- --------------- 2. 第二部分 ， 归因为主表，且归因日期来算的新增用户 -------------------
select a.dt,a.hours,
       b.country_code,
	   a.campaign_id,
	   b.platform,
	a.channel ,
    a.short_play_id,
    a.invest,
    a.campaign_name ,
    a.account_id ,
    a.optimizer,
	bitmap_agg(a.user_id ) as new_user_count
from  ad_amtch a
inner join
dim.dim_user_account_view b
on a.user_id=b.user_id
group by 1,2,3,4,5,6,7,8,9,10,11
) a

select  count(distinct new_user_count)
from

 ads.ads_ad_perspective_v4_new a1
 where dt='2025-06-05'


-- ===============付费的 验证数据对的上 ==================


select count(distinct user_id)充值订阅人数,count(distinct if(tps=1 and status in (2,5),user_id,null)) 充值人数,
count(distinct if(tps=2 and status=1,user_id,null)) 订阅人数 ,
count(distinct if(tps=2 and status=5,user_id,null)) 退订人数 ,
count(1) 充值订阅次数,
sum(dollar) 充值订阅金额,
sum(if(tps=1 and status in (2,5),dollar,0)) 充值金额,
sum(if(tps=2 and status in (1,2,5),dollar,0)) 订阅金额
from (
	select  dt,user_id,dollar,campaign_id,pay_time ,order_status as status ,1 as tps -- 内购充值
	from dwd.dwd_trade_bs_order_view
	where dt= '2025-05-05' and order_status in (2,5)
    union all
    select dt,user_id,real_dollar as dollar,campaign_id,create_time,status ,2 as tps -- 订阅
	from dwd.dwd_trade_subscription_user_view
    where dt = '2025-05-05' and status in (1,2,5)
    ) a


select  count(distinct new_user_pay_count) ,count(distinct new_user_order_count),count(distinct new_user_subscription_count),
count(distinct new_user_subscription_refund_count),
sum(new_pay_cns),
sum(new_pay_income),sum(new_order_income),sum(new_subscription_income)
from

 ads.ads_ad_perspective_v4_new a1
 where dt='2025-06-05'

    -- ---------落地页点击,验证指标没有问题 ------------

    select dt,
   sum(pv_cnt),sum(click_cnt)
from dwm.dwm_ad_click_ad_lp_1h
where dt='2025-05-05' group by 1

select     sum(pv) as pv ,
	   sum(button_clicks) as button_clicks
from

 ads.ads_ad_perspective_v4_new a1
 where dt='2025-06-05'



-- ---------广告收入 数据验证没有问题  -----------------
with
ad_impress as ( --  4.第四部分 广告收入数据  -----
    select dt,user_id,server_time,cast(get_json_object(event_extra,'$.ecpm') as decimal(32,12)) as ecpm
    from(
        select dt,user_id,event_extra,server_time,
               row_number() over(partition by dt,event_id,event_name,user_id order by server_time desc) rn
        from dwd.dwd_flow_app_event_all_view
        where dt='2025-05-05'and event_name='ad_impressions' and user_id is not null
    ) a1
    where rn=1
)
,

ad_amt  as (
select  a.dt,hour(a.server_time)+1 as hours,
        ifnull(b.country_code,'') country_code,
	   ifnull(adm.campaign_id,'') campaign_id,
	   ifnull(b.platform,'') platform,
       ifnull(adm.cp_channel,'') as channel ,
       ifnull(adm.cp_short_play_id,'') as short_play_id,
       ifnull(adm.cp_invest,'') as invest ,
       ifnull(adm.cp_campaign_name,'') as campaign_name,
       ifnull(adm.cp_account_id,'') as account_id,
       ifnull(adm.cp_optimizer,'') as optimizer,
      sum(a.ecpm) as new_ad_income
from  ad_impress a
inner join dim.dim_user_account_view b
 on a.user_id=b.user_id
    left join  (-- 具体匹配ad_match 归因表 ，用户上一次归因
        select id, user_id, campaign_id, create_time, create_time2,
		cp_channel,cp_short_play_id,cp_invest,cp_campaign_name,cp_account_id,cp_optimizer
        from(
            select id, user_id, campaign_id, create_time,cp_channel,cp_short_play_id,cp_invest,cp_campaign_name,cp_account_id,cp_optimizer,
			lead(create_time,1,'9999-12-31 23:59:59') over(partition by user_id order by create_time)  create_time2
            from dwd.dwd_ad_bs_ad_match_view
            where  is_valid_report_v3 = 1 and trim(campaign_id) <>  ''
        ) t
    ) adm  on a.user_id = adm.user_id and a.server_time >=adm.create_time and a.server_time <adm.create_time2
group by 1,2,3,4,5,6,7,8,9,10,11
)

select sum(new_ad_income) from ad_amt

*/


--  报表指标
-- 新增roi = 充值订阅+广告收入 /投放花费

/*

 -- 'fb' ,'tt'


 select  dt,sum(spend) spend,
 sum(spend)/ count(distinct new_user_count) as CPI,
  sum(spend)/ count(distinct new_user_pay_count) as CAC,
  sum(a1.impressions) AS 展示次数 ,
  sum(a1.clicks) AS 点击量,
 sum(a1.clicks)/  sum(a1.impressions) as CTR,
count(distinct new_user_count)/  sum(a1.clicks) as CVR ,
sum(spend)/ sum(button_clicks) as CPC,
   sum(spend)/  sum(a1.impressions) as CPM,
   sum(pv) as 落地页pv,
   sum(button_clicks) as 按钮点击次数
from
 ads.ads_ad_perspective_v4 a1
 where  dt>='2025-05-31'  group by 1 order by 1 desc
--  and campaign_name='app-ff_channel-tt_invest-w2a_system-all_optimist-gcq_date-0601_shortid-100922_unlocktype-auto_paypoint-auto_epprice-auto_feesku-auto_adswitch-0_gcq-6'
 --  and optimizer  in ('byrd') -- ('andy','austin','breee')
 -- and invest ='w2a'
  -- and  optimizer_group_id in (1)
  and language_code in ('en')
  and  country_code in ('US')
 -- AND  account_id=7498305717141848082
  and campaign_id =1833645778197570
 and platform in (2)
 -- and channel in ('fb')
group by 1
order by 1 desc

*/


/*


--  与report_v3 表对比数据 -----------------------


 

 select a.dt ,a.新增人数-b.新增人数,round(a.新增总收入含广告-b.新增总收入含广告,3),a.付费人数-b.付费人数,a.内购人数-b.内购人数,
a.订阅人数-b.订阅人数,a.退订人数-b.退订人数,round(a.新增总收入-b.新增总收入,3),round(a.内购收入-b.内购收入,3),round(a.订阅收入-b.订阅收入,3),
round(a.广告收入-b.广告收入,3),
a.dau-b.dau as dau,
a.`总收入`-b.总收入 as 总收入
,a.`总收入` as a ,b.`总收入` as b
 from
 (
 select dt ,
  count(distinct b.new_user_count) 新增人数,
  sum(b.new_all_income) 新增总收入含广告,
  count(distinct b.new_user_pay_count) 付费人数,
 count(distinct b.new_user_order_count)内购人数,
 count(distinct b.new_user_subscription_count) 订阅人数,
count(distinct b.new_user_subscription_refund_count) 退订人数,
--  sum(b.new_pay_cns) 付费次数,
  sum(b.new_pay_income) 新增总收入,
  sum(b.new_order_income) 内购收入,
  sum(b.new_subscription_income)订阅收入,
  sum(b.new_ad_income) 广告收入,
  count(distinct dau) as dau ,
  sum(in_app_amt)+sum(sub_amt) +sum(ad_fix_amt) as 总收入
  from
    ads.ads_ad_perspective_v4 b
 where  dt>='2025-04-19'
 group by 1
 order by 1
 ) a
     left join
     (
 select
  dt,
   count(distinct new_unt) 新增人数,
   sum(new_user_income_fix) 新增总收入含广告,
      count(distinct new_pay_unt) 付费人数,
	      count(distinct new_order_unt)内购人数,
	   count(distinct new_sub_unt) 订阅人数,
       -- sum(new_user_pay_count) 付费人数,
	  --   sum( new_user_order_count) 内购人数,
		-- sum(new_user_subscription_count) 订阅人数,
		 sum(new_user_subscription_refund_count) 退订人数,
  sum(new_user_pay) 新增总收入,
     sum(new_user_order) 内购收入,
 sum(new_user_subscription) 订阅收入,
   sum(new_ad_income_fix) 广告收入,
     count(distinct dau) as dau ,
  sum(all_income_fix) as 总收入
  from
   ads.ads_bs_day_report_v3 a1
 where  dt>='2025-04-19'
 group  by 1
 order by 1
) b on a.dt=b.dt
 order by 1




select a.dt ,round(a.spend-b.spend,3),round(a.impressions-b.impressions,3),round(a.clicks-b.clicks,3),
   round(a.落地页pv-b.落地页pv,3),round(a.按钮点击次数-b.按钮点击次数,3),round(a.spend_net-b.spend_net,3)
   from (
   select  dt,sum(spend) spend,
  sum(a1.impressions) AS impressions,
	   sum(a1.clicks) AS clicks,
     sum(pv) as 落地页pv,
   sum(button_clicks) as 按钮点击次数,
 sum(a1.spend_net) as spend_net
from
ads.ads_ad_perspective_v4_new a1
 where  dt>='2025-04-19'
 group by 1
 order by 1
 )  a
 left join
 (
select  dt,sum(spend) spend,
	   sum(a1.impressions) AS impressions,
	   sum(a1.clicks) AS clicks,
     sum(pv) as 落地页pv,
   sum(button_clicks) as 按钮点击次数,
sum(a1.spend_net) as spend_net
from
 ads.ads_bs_day_report_v3 a1
 where  dt>='2025-04-19'
 group by 1
 order by 1 )  b
 on a.dt=b.dt
 order by 1







*/