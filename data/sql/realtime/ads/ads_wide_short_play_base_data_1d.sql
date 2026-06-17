
insert overwrite   ads.`ads_wide_short_play_base_data_1d`	 partition(dt='${date_var}')  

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
),

pay_date as ( -- ------------3.第三部分，充值数据 ------------------------
select a.dt,
    b.country_code,
    a.campaign_id,
    a.platform,
	a.short_play_id,--  充值自带的剧Id
--   投放信息主要通过充值表的 campaign_id取关联维度表获取才是准确的------
   e.channel ,
   e.short_play_id as ad_short_play_id, --  广告归因剧Id
-- ---------------内购的指标 --------------------
    sum(case when (a.dt=b.dt or c.dt is not null) and a.status in (2,5)  and a.tps=1 then a.dollar end) as new_iap_amt,
		-- 2025-07-31 新增字段：当日内购收入--
	 sum(case when  a.status in (2,5)  and a.tps=1 then a.dollar end) as iap_amt, --  内购收入
	 sum(case when  a.status in (2,5)  and a.tps=1 then a.pay_cnt end) as iap_pay_cnt, --  内购订单数
	 bitmap_agg(case when  a.status in (2,5)  and a.tps=1 then a.user_id end) as iap_pay_unt, --  内购人数
	 bitmap_agg(case when  (a.dt=b.dt or c.dt is not null) and a.status in (2,5)  and a.tps=1 then a.user_id end) as new_iap_pay_unt, --  新增内购人数
-- ---------------订阅的指标 --------------------
	 sum(case when  (a.dt=b.dt or c.dt is not null) and  a.status in (1,2,5) and a.tps=2 then a.dollar end) as new_sub_amt,
	-- 2025-07-31 新增字段： 当日订阅收入
	 sum(case when   a.status in (1,2,5) and a.tps=2 then a.dollar end) as sub_amt, -- 订阅收入
	 sum(case when   a.status in (1,2,5) and a.tps=2 then a.pay_cnt end) as sub_pay_cnt, -- 订阅订单数
	 bitmap_agg(case when   a.status in (1,2,5) and a.tps=2 then a.user_id end) as sub_pay_unt, -- 订阅人数
	 bitmap_agg(case when   (a.dt=b.dt or c.dt is not null) and a.status in (1,2,5) and a.tps=2 then a.user_id end) as new_sub_pay_unt -- 新增订阅人数
from (
  -- --------------内购 + 订阅的数据 合并一起
	select  dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,short_play_id,pay_cnt,platform,
	order_status as status ,1 as tps -- 内购充值
	from  dwm.dwm_trade_user_order_1d
	where dt= '${date_var}' and order_status in (2,5)
    union all
    select dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,short_play_id,pay_cnt,platform,
	status ,2 as tps -- 订阅
	from  dwm.dwm_trade_user_subscribe_1d
    where dt = '${date_var}' and status in (1,2,5)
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
group by 1,2,3,4,5,6,7
) ,
-- ------------------广告收入 --------------------------
ad_amt  as (

    select  ad.dt,
        acc.country_code, --  维度选取与 ads_bs_day_report_v3 保持一致
	    ad.campaign_id,
		ad.short_play_code, 
	    ad.platform,   --  维度选取与 ads_bs_day_report_v3 保持一致
        d.channel ,
        d.short_play_id as  ad_short_play_id,
   sum(if(ad.reg_tm = ad.dt or adm.dt = ad.dt, ifnull(ad.ecpm * fix.rate,ad.ecpm),0)) as new_ad_amt,
      -- 2025-07-31 新增字段：  当日广告收入
	  sum(ifnull(ad.ecpm * fix.rate,ad.ecpm)) as ad_amt --  当日广告收入
    from (
 select     dt,user_id,ad_unit_id,ecpm,date(reg_tm) as reg_tm,campaign_id,country_code,platform,short_play_code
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
               on  ad.dt = fix.dt and  ifnull(ad.country_code,'') = ifnull(fix.country_code,'') and ad.ad_unit_id = fix.ad_unit and fix.dt= '${date_var}'
			   left join -- 获取归因信息 ---------------
          dim.dim_mg_campaign_info_view d
           on ad.campaign_id=d.campaign_id
group by 1,2,3,4,5,6,7

)
 
 ,
 -- ----------------------------总收入，区分归因与自然用户 ---------------------------------
total_data as (
 select dt,user_type,  ifnull(country_code,'') country_code,platform, ifnull(channel,'') as  channel,ifnull(short_play_id,'') short_play_id,
sum(iap_amt) iap_amt,
sum(sub_amt)  sub_amt,
sum(ad_amt) ad_amt,
 
sum(ifnull(new_pay_amt,0)) +sum(ifnull(new_ad_amt,0))  as new_user_amt,
sum(ifnull(iap_amt,0))+sum(ifnull(sub_amt,0))+sum(ifnull(ad_amt,0)) as total_amt ,
	sum(iap_pay_cnt) as iap_pay_cnt,
	bitmap_union(iap_pay_unt) iap_pay_unt,
	bitmap_union(new_iap_pay_unt) new_iap_pay_unt,
	sum(sub_pay_cnt) as sub_pay_cnt,
	bitmap_union(sub_pay_unt) sub_pay_unt,
	bitmap_union(new_sub_pay_unt) new_sub_pay_unt


 from (
  -- ---------------------------付费收入---------------------------
  --   自然的
select dt,
    2 as   user_type ,
    country_code,
    platform,
    '' as channel ,
    short_play_id,
	sum(iap_amt) iap_amt,
	sum(sub_amt)  sub_amt,
	sum(ifnull(new_iap_amt,0))+sum(ifnull(new_sub_amt,0)) as new_pay_amt ,
	0 as new_ad_amt,
	0 as ad_amt ,
	sum(iap_pay_cnt) as iap_pay_cnt,
	bitmap_union(iap_pay_unt) iap_pay_unt,
	bitmap_union(new_iap_pay_unt) new_iap_pay_unt,
	sum(sub_pay_cnt) as sub_pay_cnt,
	bitmap_union(sub_pay_unt) sub_pay_unt,
	bitmap_union(new_sub_pay_unt) new_sub_pay_unt
from 
pay_date a 
where campaign_id is  null 
group by 1,2,3,4,5,6
 union all 
 -- 归因的
 select dt,
    1 as   user_type ,
    country_code,
    platform,
    channel ,
    ad_short_play_id as short_play_id,
	sum(iap_amt) iap_amt,
	sum(sub_amt)  sub_amt,
	sum(ifnull(new_iap_amt,0))+sum(ifnull(new_sub_amt,0)) as new_pay_amt ,
	0 as new_ad_amt,
	0 as ad_amt ,
		sum(iap_pay_cnt) as iap_pay_cnt,
	bitmap_union(iap_pay_unt) iap_pay_unt,
	bitmap_union(new_iap_pay_unt) new_iap_pay_unt,
	sum(sub_pay_cnt) as sub_pay_cnt,
	bitmap_union(sub_pay_unt) sub_pay_unt,
	bitmap_union(new_sub_pay_unt) new_sub_pay_unt
from
pay_date a 
where campaign_id is not null 
group by 1,2,3,4,5,6

 union all 
 -- -----------------------------------广告收入 ----------------------------
 -- -----------自然的 --------------
 select   a.dt,
    2 as   user_type ,
    a.country_code,
    a.platform,
    '' as channel ,
    b.short_play_id,
	0 ,0,0,
	sum(a.new_ad_amt) as new_ad_amt,
	sum(a.ad_amt) as ad_amt,
   0,null as iap_pay_unt,null as new_iap_pay_unt,0,null as sub_pay_unt,null as new_sub_pay_unt
 from ad_amt a 
 left join 
 dim.dim_short_play_id_info b 
 on a.short_play_code=b.short_play_code
 where a.campaign_id is null 
 group by 1,2,3,4,5,6
 union all 
 -- 归因的
 select dt,
    1 as   user_type ,
    country_code,
    platform,
    channel ,
    ad_short_play_id as short_play_id,
		0 ,0,0,
	sum(a.new_ad_amt) as new_ad_amt,
	sum(a.ad_amt) as ad_amt ,
   0,null as iap_pay_unt,null as new_iap_pay_unt,0,null as sub_pay_unt,null as new_sub_pay_unt
from 
ad_amt a 
where campaign_id is not null 
group by 1,2,3,4,5,6
 ) a  group by 1,2,3,4,5,6
 )

 
 
 
 select 
       a.dt ,
	   md5(concat_ws('_',a.user_type,case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end,ifnull(a.country_code,'other'),c.short_play_code,a.channel))md5_key,
	  a.user_type ,--  归因类型
	 case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
	ifnull(a.country_code,'other') country_code,
     cast(c.short_play_code as int) short_play_code, --   归因剧 
	 a.channel, -- 媒体值
c.short_play_name,
c.fst_language_code            ,
c.fst_language_name            ,
cast(c.total_episodes as int)          ,
c.release_time             ,
c.short_play_name_alias    ,
cast(c.short_play_type as int)       ,
c.class_id                 ,
c.sub_class_id             ,
c.class_name               ,
c.sub_class_name           ,
cast(c.content_type as int)            , 
 a.iap_amt,   -- 内购
 a.sub_amt,   -- 订阅
 a.ad_amt,    -- 广告
 a.new_user_amt,
a.total_amt,  --  总收入
a.cost_amt,
a.iap_pay_cnt,
a.iap_pay_unt,
a.new_iap_pay_unt,
a.sub_pay_cnt,
a.sub_pay_unt,
a.new_sub_pay_unt,
now() as etl_tm
 from (
 select 
COALESCE(ad.dt,ca.dt) dt ,
COALESCE(ad.user_type,ca.user_type) user_type,
COALESCE(ad.channel,ca.channel) channel,
COALESCE(ad.short_play_id,ca.short_play_id) short_play_id,
COALESCE(ad.platform,ca.platform) platform,
COALESCE(ad.country_code,ca.country_code) country_code,
sum(ad.iap_amt) as iap_amt,sum(ad.sub_amt) as sub_amt,sum(ad.ad_amt)  as ad_amt,
sum(ad.new_user_amt)  as new_user_amt,
sum(ad.total_amt) as total_amt,
sum(ca.cost_amt) as cost_amt,
	sum(ad.iap_pay_cnt) as iap_pay_cnt,
	bitmap_union(ad.iap_pay_unt) iap_pay_unt,
	bitmap_union(ad.new_iap_pay_unt) new_iap_pay_unt,
	sum(ad.sub_pay_cnt) as sub_pay_cnt,
	bitmap_union(ad.sub_pay_unt) sub_pay_unt,
	bitmap_union(ad.new_sub_pay_unt) new_sub_pay_unt

 from 
total_data ad 

 full join 
	--  投放消耗
(select dt,1 as   user_type ,
 ifnull(country_code,'') country_code,
case when platform in(-1,1) then 1
     when platform in(-2,2) then 2
     when platform is null then -99
     else platform
    end as platform,
 ifnull(channel,'') as  channel,
ifnull(short_play_id,'') short_play_id
,sum(cost_amt) cost_amt from dwm.dwm_ad_advert_place_cost_1d  
where dt='${date_var}'
group by 1,2,3,4,5,6
)  ca 
 on ad.dt=ca.dt and  ad.user_type=ca.user_type and ad.platform=ca.platform and ad.country_code=ca.country_code  and ad.short_play_id=ca.short_play_id and ad.channel=ca.channel
 group by 1,2,3,4,5,6
 	) a 
left join 
dim.dim_short_play_id_info c 
on a.short_play_id=c.short_play_id
 