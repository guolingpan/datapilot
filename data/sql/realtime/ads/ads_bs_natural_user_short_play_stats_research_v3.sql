INSERT overwrite ads.ads_bs_natural_user_short_play_stats_research_v3 PARTITION(dt='${date_var}')
with ad_fix as (
   
    select 
      1 + ifnull(target_ad_income_fix *      rate /new_ad_income_fix,0)                                      new_rate,
      1 + ifnull(target_ad_income_fix * (1 - rate)/(all_ad_income_fix - new_ad_income_fix),0)                normal_rate

    from  (
        select 
             sum(new_ad_income_fix)                                    new_ad_income_fix
            ,sum(all_ad_income_fix) * 0.02                             target_ad_income_fix
            ,sum(all_ad_income_fix)                                    all_ad_income_fix
            ,bitmap_union_count(new_unt)/bitmap_union_count(dau)       rate
       
        from ads.ads_bs_day_report_v3
        where dt = '${date_var}'
    ) t 
)

, natural_ad_fix as (
-- -------------------- 获取自然用户的广告收入 -----------------------
  select  ad.dt,
        adm.country_code, --  维度选取与 ads_bs_day_report_v3 保持一致
		s.short_play_id, 
	    ad.platform,   --  维度选取与 ads_bs_day_report_v3 保持一致
      sum(if(ad.reg_tm = ad.dt or adm.dt = ad.dt, ad.ecpm ,0) * ad_fix.new_rate) as new_ad_income, 
       sum(if(ad.reg_tm = ad.dt or adm.dt = ad.dt, ifnull(ad.ecpm * fix.rate,ad.ecpm),0) * ad_fix.new_rate ) as new_ad_income_fix,

      sum(case when ad.reg_tm = ad.dt or adm.dt = ad.dt then ecpm    * ad_fix.new_rate
                else  ecpm                                            * ad_fix.normal_rate end
            )  all_ad_income,

      sum(case when ad.reg_tm = ad.dt or adm.dt = ad.dt then ecpm    * ifnull(fix.rate,1) * ad_fix.new_rate
                else  ecpm                                            * ifnull(fix.rate,1) * ad_fix.normal_rate end
            )  all_ad_income_fix


    from (
 select     dt,user_id,ad_unit_id,ecpm,date(reg_tm) as reg_tm,campaign_id,country_code,platform,short_play_code
           from  dwm.dwm_ad_user_ad_revenue_1d
           where dt = '${date_var}' and ecpm > 0  and  (campaign_id is null or campaign_id='') -- campaign_id 为空的
                ) ad
               left join  dim.dim_user_account_view acc
               on ad.user_id = acc.user_id
			   left join 
			     -- ------归因表去重处理,仅用来判断当天是否是归因用户  -------
                (
                    select dt,country_code,platform,ifnull(user_id,match_id) user_id
                    from  ads.ads_wide_user_create_v3_1d
                    where dt = '${date_var}'
                 ) adm
		       on ad.user_id=adm.user_id
               left join dim.dim_admob_amt_fix_rate_info fix
               on  ad.dt = fix.dt and  ifnull(ad.country_code,'') = ifnull(fix.country_code,'') and ad.ad_unit_id = fix.ad_unit and fix.dt= '${date_var}'	
	      left join dim.dim_short_play_id_info s on ad.short_play_code=s.short_play_code			
          left join  ad_fix             on 1 = 1  
group by 1,2,3,4   
	),
	nature as (
    select acc.dt,ifnull(acc.country_code,0) as country_code,
           ifnull(acc.short_play_id,0)  as short_play_id,
           ifnull(acc.platform,0) as platform,
           count(distinct acc.user_id ) as new_user_count,
           bitmap_agg(acc.user_id) as new_unt
    from dim.dim_user_account_view acc
    left join dwd.dwd_ad_bs_ad_match_view adm on adm.user_id = acc.user_id and adm.dt <= acc.dt
    where acc.create_time >= '${date_var}' and acc.create_time <  date_add('${date_var}', INTERVAL 1 DAY)
        and adm.campaign_id is null
    group by 1,2,3,4
)
,

t1 as (

    select pay.dt,ifnull(adm.country_code,0) as country_code,ifnull(pay.short_play_id,0) as short_play_id,ifnull(adm.platform,0) as platform,
           sum(pay.dollar) as all_pay,
           sum(pay.order_dollar) as all_order,
           sum(pay.subscription_dollar) as all_subscription,
           sum(if(adm.dt is not null,pay.dollar,0)) as new_user_pay,
           sum(if(adm.dt is not null,pay.order_dollar,0)) as new_user_order,
           sum(if(adm.dt is not null,pay.subscription_dollar,0)) as new_user_subscription,
           count(distinct pay.user_id) as pay_user_count,
           count(distinct pay.order_user_id) as order_user_count,
           count(distinct pay.subscription_user_id) as subscription_user_count,
           count(distinct if(adm.dt is not null,pay.user_id,null)) as new_user_pay_count,
           count(distinct if(adm.dt is not null,pay.order_user_id,null)) as new_user_order_count,
           count(distinct if(adm.dt is not null,pay.subscription_user_id,null)) as new_user_subscription_count,
           count(distinct rf_subscription_user_id) as subscription_refund_count,
           count(distinct if(adm.dt is not null,rf_subscription_user_id,null)) as new_user_subscription_refund_count,

           bitmap_agg(pay.user_id)               as pay_unt,
           bitmap_agg(pay.order_user_id)         as order_unt,
           bitmap_agg(pay.subscription_user_id)  as subscription_unt,

           bitmap_agg(if(adm.dt is not null,pay.user_id,null))               as new_pay_unt,
           bitmap_agg(if(adm.dt is not null,pay.order_user_id,null))         as new_order_unt,
           bitmap_agg(if(adm.dt is not null,pay.subscription_user_id,null))  as new_subscription_unt,

           bitmap_agg(rf_subscription_user_id)                           as refund_unt,
           bitmap_agg(if(adm.dt is not null,rf_subscription_user_id,null))       as new_refund_unt

    from(
 
        select dt,1 as type,user_id,if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,short_play_id,
               pay_amt as dollar, -- 总
               pay_amt as order_dollar,user_id as order_user_id, -- order
               0 as subscription_dollar,null as subscription_user_id, -- subscription
               0 as rf_subscription_dollar,null as rf_subscription_user_id, -- re_subscription
               ad_match_id,order_status
        from dwm.dwm_trade_user_order_research_view
        where dt>='${date_var}'and dt<date_add('${date_var}', INTERVAL 1 DAY) and order_status in (2 ,5)
        union all
        select dt,2 as type,user_id,if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,short_play_id,
               if(status in(1,2,5),pay_amt,0) as dollar,
               0 as order_dollar,null as order_user_id,
               if(status in(1,2,5),pay_amt,0) as subscription_dollar,if(status in(1,2,5),user_id,null) as subscription_user_id,
               if(status in(4,5),pay_amt,0) as rf_subscription_dollar,if(status in(4,5),user_id,null) as rf_subscription_user_id,
               ad_match_id,status
        from dwm.dwm_trade_user_subscribe_1d
        where dt>='${date_var}'and dt<date_add('${date_var}', INTERVAL 1 DAY) and status in (1,2,4,5)
 
    ) pay
   left join ads.ads_wide_user_create_v3_1d adm   on pay.user_id = ifnull(adm.user_id,adm.match_id) and pay.dt = adm.dt 
 where pay.campaign_id is null
    group by 1,2,3,4

)



select dt,country_code,short_play_id,platform,sum(all_income),sum(all_pay),sum(all_ad_income),sum(new_user_income),
       sum(new_user_pay),sum(new_ad_income),sum(new_user_count),sum(new_user_pay_count),sum(pay_user_count),sum(all_order),sum(all_subscription),
       sum(new_user_order),sum(new_user_subscription),sum(order_user_count),sum(subscription_user_count),sum(new_user_order_count),sum(new_user_subscription_count),
       now(),now(),sum(all_income_fix),sum(all_ad_income_fix),sum(new_user_income_fix),sum(new_ad_income_fix),
       sum(subscription_refund_count),sum(new_user_subscription_refund_count),
       bitmap_union(new_unt),
       bitmap_union(pay_unt),
       bitmap_union(order_unt),
       bitmap_union(subscription_unt),
       bitmap_union(new_pay_unt),
       bitmap_union(new_order_unt),
       bitmap_union(new_subscription_unt),
       bitmap_union(refund_unt),
       bitmap_union(new_refund_unt)
from(
select coalesce(t1.dt,nature.dt,natural_ad_fix.dt) as dt,
    ifnull(coalesce(t1.country_code,nature.country_code, natural_ad_fix.country_code),0) as country_code,
    ifnull(coalesce(t1.short_play_id,nature.short_play_id, natural_ad_fix.short_play_id),0) as short_play_id,
    (ifnull(all_pay,0)+ifnull(all_ad_income,0)) as all_income,
    ifnull(all_pay,0) as all_pay,
    ifnull(all_ad_income,0) as all_ad_income,
    (ifnull(new_user_pay,0)+ifnull(new_ad_income,0)) as new_user_income,
    ifnull(new_user_pay,0) as new_user_pay,
    ifnull(new_ad_income,0) as new_ad_income,
    ifnull(new_user_count,0) as new_user_count,
    ifnull(new_user_pay_count,0) as new_user_pay_count,
    ifnull(pay_user_count,0) as pay_user_count,
    ifnull(all_order,0) as all_order,
    ifnull(all_subscription,0) as all_subscription,
    ifnull(new_user_order,0) as new_user_order,
    ifnull(new_user_subscription,0) as new_user_subscription,
    ifnull(order_user_count,0) as order_user_count,
    ifnull(subscription_user_count,0) as subscription_user_count,
    ifnull(new_user_order_count,0) as new_user_order_count,
    ifnull(new_user_subscription_count,0) as new_user_subscription_count,
    (ifnull(all_pay,0)+ifnull(all_ad_income_fix,0)) as all_income_fix,
    ifnull(all_ad_income_fix,0) as all_ad_income_fix,
    (ifnull(new_user_pay,0)+ifnull(new_ad_income_fix,0)) as new_user_income_fix,
    ifnull(new_ad_income_fix,0) as new_ad_income_fix,
    ifnull(coalesce(t1.platform,nature.platform,natural_ad_fix.platform),0) as platform,
    ifnull(subscription_refund_count,0) as subscription_refund_count,
    ifnull(new_user_subscription_refund_count,0) as new_user_subscription_refund_count,
    ifnull(new_unt,bitmap_empty()) as new_unt,
    ifnull(pay_unt,bitmap_empty()) as pay_unt,
    ifnull(order_unt,bitmap_empty()) as order_unt,
    ifnull(subscription_unt,bitmap_empty()) as subscription_unt,
    ifnull(new_pay_unt,bitmap_empty()) as new_pay_unt,
    ifnull(new_order_unt,bitmap_empty()) as new_order_unt,
    ifnull(new_subscription_unt,bitmap_empty()) as new_subscription_unt,
    ifnull(refund_unt,bitmap_empty()) as refund_unt,
    ifnull(new_refund_unt,bitmap_empty()) as new_refund_unt
from 
t1 t1
full join nature on t1.dt=nature.dt and t1.country_code = nature.country_code and t1.short_play_id = nature.short_play_id and t1.platform = nature.platform
full join natural_ad_fix natural_ad_fix on
    t1.dt=natural_ad_fix.dt and t1.country_code = natural_ad_fix.country_code and t1.short_play_id = natural_ad_fix.short_play_id and t1.platform = natural_ad_fix.platform
)t2
group by 1,2,3,4;
