




insert overwrite ads.ads_bs_natural_user_short_play_stats_v2 PARTITION(dt='${date_var}')

--   自然新增用户的收入指标 -----------------------

with   tmp_natrual_user_short_play_v2  as
(
              select '${date_var}' as dt,
        ifnull(b.country_code,'')  country_code
        ,ifnull(b.short_play_id,0)  short_play_id
        ,sum(if(a.flag = 'order'        , a.real_dollar, 0 )) all_order
        ,sum(if(a.flag = 'subscription' , a.real_dollar, 0 )) all_subscription
        ,sum(if(a.flag = 'ad'           , a.real_dollar, 0 )) all_ad_income
        ,sum(if(a.flag = 'ad'           , a.fix_dollar, 0 ))  all_ad_income_fix

        ,sum(if(a.flag = 'order'        and b.is_new_user = 'Y'  , a.real_dollar, 0 )) new_user_order
        ,sum(if(a.flag = 'subscription' and b.is_new_user = 'Y'  , a.real_dollar, 0 )) new_user_subscription
        ,sum(if(a.flag = 'ad'           and b.is_new_user = 'Y'  , a.real_dollar, 0 )) new_ad_income
        ,sum(if(a.flag = 'ad'           and b.is_new_user = 'Y'  , a.fix_dollar, 0 ))  new_ad_income_fix

        ,count(distinct if( a.flag <> 'refund', a.user_id,null))               pay_user_count

        ,count(distinct if( a.flag = 'order'        ,  a.user_id , null ))    order_user_count
        ,count(distinct if( a.flag = 'subscription' ,  a.user_id , null ))    subscription_user_count
        ,count(distinct if( a.flag = 'refund'       ,  a.user_id , null ))    refund_user_count
        ,count(distinct if( a.flag = 'ad'           ,  a.user_id , null ))    ad_income_user_count

        ,count(distinct if(a.flag <> 'refund'       and b.is_new_user = 'Y'  ,  a.user_id  , null) )    new_user_pay_count
        ,count(distinct if(a.flag = 'order'         and b.is_new_user = 'Y'  ,  a.user_id  , null ))    new_user_order_count
        ,count(distinct if(a.flag = 'subscription'  and b.is_new_user = 'Y'  ,  a.user_id  , null ))    new_user_subscription_count
        ,count(distinct if(a.flag = 'refund'        and b.is_new_user = 'Y'  ,  a.user_id  , null ))    new_user_refund_count
        ,count(distinct if(a.flag = 'ad'            and b.is_new_user = 'Y'  ,  a.user_id  , null ))    new_user_ad_income_count

        from( --   内购 -----
		select user_id, pay_amt as real_dollar, 0    fix_dollar, 'order'  flag
        from dwm.dwm_trade_user_order_1d
        where  dt='${date_var}' and   order_status in (2,5)    
        union all --   订阅，退订  
        select user_id, pay_amt as real_dollar, 0    fix_dollar,  
		                                                     case when  status in (1,2,5) then 'subscription' 
                                                                  when  status in (4,5)  then 'refund'  end as flag
        from dwm.dwm_trade_user_subscribe_1d
        where dt='${date_var}' and  status in (1,2,4,5)     
        union all
		
		-- ---------------修正后的广告数据 ----------------------
		select ad.user_id,ad.real_dollar,ad.real_dollar * ifnull(fix.rate,1)  fix_dollar, 'ad'  flag
		from 
		(select dt,user_id,reg_country_code,ad_unit_id,sum(ecpm) as real_dollar
	from	dwm.dwm_ad_user_ad_revenue_1d 
		where dt ='${date_var}' group by 1,2,3,4
		) ad 
		left join 
        dim.dim_admob_amt_fix_rate_info fix 
        on  ad.dt=fix.dt and ad.ad_unit_id=fix.ad_unit and ad.reg_country_code=fix.country_code
		 ) a
        left join
		(  -- ---------关联账户表 -------------------
        select user_id,country_code,short_play_id ,device_code,if(dt = '${date_var}','Y',null) is_new_user
        from  dim.dim_user_account_view 
        ) b on a.user_id = b.user_id
        left join dwd.dwd_ad_bs_ad_match_view c 
		    on a.user_id = c.user_id and c.is_stat_report = 1
        left  join dim.dim_white_device_view d on   b.device_code = d.device_code or b.user_id = d.user_id
		--   过滤掉广告归因的来的用户和 不是黑名单的用户 
        where c.campaign_id is null and (d.device_code is null or d.user_id is null)
        group by 1,2,3 
) 


select
     b.dt
    ,ifnull(b.country_code,'')
    ,ifnull(b.short_play_id,0)
    ,ifnull(b.all_order,0) + ifnull(b.all_subscription,0) + ifnull(b.all_ad_income,0)                              all_income
    ,ifnull(b.all_order,0) + ifnull(b.all_subscription ,0)                                               all_pay
    ,b.all_ad_income
    ,ifnull(b.new_user_order,0) + ifnull(b.new_user_subscription,0) + ifnull(b.new_ad_income ,0)                   new_user_income
    ,ifnull(b.new_user_order,0) + ifnull(b.new_user_subscription,0)                                     new_user_pay
    ,b.new_ad_income
    ,a.new_user_count
    ,b.new_user_pay_count
    ,b.pay_user_count
    ,b.all_order
    ,b.all_subscription
    ,b.new_user_order
    ,b.new_user_subscription
    ,b.order_user_count
    ,b.subscription_user_count
    ,b.new_user_order_count
    ,b.new_user_subscription_count
    ,now() create_time
    ,now() update_time
    ,ifnull(b.all_order,0) + ifnull(b.all_subscription,0) + ifnull(b.all_ad_income_fix,0)                              all_income_fix
    ,b.all_ad_income_fix
    ,ifnull(b.new_user_order,0) + ifnull(b.new_user_subscription,0) + ifnull(b.new_ad_income_fix,0)                    new_user_income_fix
    ,b.new_ad_income_fix
    ,b.refund_user_count
    ,b.new_user_refund_count

from  --  主要获取指标是  国家、短剧id维度下 ，自然新增用户数
(    
select 
    ifnull(a.country_code,'') country_code,
    ifnull(a.short_play_id,0) short_play_id,
count(distinct a.user_id) as new_user_count
    from dim.dim_user_account_view a 
--   关联广告归因表 ，排除掉不在归隐表里的用户 
 left join dwd.dwd_ad_bs_ad_match_view c 
  on a.user_id = c.user_id and c.is_stat_report = 1 
where
 c.campaign_id is null 
group by 1 ,2
)  a
inner join   tmp_natrual_user_short_play_v2 b on a.country_code = b.country_code and a.short_play_id  = b.short_play_id
;





 












 