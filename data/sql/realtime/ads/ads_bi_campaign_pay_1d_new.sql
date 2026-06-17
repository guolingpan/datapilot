insert overwrite ads.ads_bi_campaign_pay_1d_new partition(dt = '${date_var}')

with campaign_match as (
    select * 
    from (
        select 
        a.dt
        ,a.id
        ,a.user_id
        ,a.utm_source
        ,a.create_time
        ,a.campaign_id
        ,lead(a.create_time,1,'9999-12-31 23:59:59') over(partition by a.user_id order by a.create_time)  create_time2
        ,row_number()                              over(partition by a.user_id order by a.create_time)  campaign_rnk
        ,c.return_cycle
        from  dwd.dwd_ad_bs_ad_match_view  a
        left join  dim.dim_bs_promotion_view    b       on a.campaign_id = b.campaign_id
        left  join  dim.dim_mg_distribution_team_view  c on b.team_id     = c.team_id         
        where dt<= '${date_var}'
    ) t 
    where campaign_rnk = 1 and lower(utm_source) = 'cps'
)

, order_tb as (
    select
        a.dt
        ,ifnull(a.country_code,'')                     country_code
        ,ifnull(a.campaign_id,'')                      campaign_id
        ,ifnull(a.platform,0)                          platform
        ,sum(a.dollar)                                 campaign_order
        ,sum(if(a.dt = b.dt ,a.dollar,0))              new_user_order
        ,bitmap_agg(if(a.dt = b.dt ,a.user_id,0))      new_order_unt
    from (
        select  dt,user_id,dollar,country_code,campaign_id,platform,ad_match_id,pay_time
        from dwd.dwd_trade_bs_order_view 
        where dt = '${date_var}'and  order_status  = 2

        union all 

        select 
            w1.dt,null user_id,w1.dollar,w2.country_code,w2.campaign_id,w2.platform,w2.ad_match_id,w2.pay_time
        from  dwd.dwd_trade_bs_order_view w1 
        left join  (
            select *  from  dwd.dwd_trade_bs_order_view  where order_status = 2
        ) w2  on replace(w1.order_no,'-refund','') = w2.order_no
        where w1.dt = '${date_var}'and w1.order_status in (4,5)
    )       a 
    join campaign_match                    b on a.ad_match_id = b.id and b.create_time2 > a.pay_time
    where a.dt = '${date_var}'and  TIMESTAMPDIFF(SECOND, b.create_time, a.pay_time) between 0 and 3600 * 24 * b.return_cycle
    group by 1,2,3,4
)

,subscription as (
    select
        a.dt
        ,ifnull(a.country_code,'')                     country_code
        ,ifnull(a.campaign_id,'')                      campaign_id
        ,ifnull(a.platform,0)                          platform
        ,sum(a.real_dollar)                            campaign_subscription
        ,sum(if(a.dt = b.dt ,a.real_dollar,0))         new_user_subscription
        ,bitmap_agg(if(a.dt = b.dt ,a.user_id,0))      new_subscription_unt
    from (
        select  dt,user_id,real_dollar,country_code,campaign_id,platform,ad_match_id,pay_time
        from dwd.dwd_trade_subscription_user_view 
        where dt = '${date_var}'and  status  in (1,2)

        union all 

        select 
            w1.dt,null user_id,w1.real_dollar,w2.country_code,w2.campaign_id,w2.platform,w2.ad_match_id,w2.pay_time
        from  dwd.dwd_trade_subscription_user_view w1 
        left join  (
            select *  from  dwd.dwd_trade_subscription_user_view  where status in (1, 2)
        ) w2  on replace(w1.order_no,'-refund','') = w2.order_no
        where w1.dt = '${date_var}'and w1.status in (4,5)
    )       a 
    join campaign_match                    b on a.ad_match_id = b.id and b.create_time2 > a.pay_time
    where a.dt = '${date_var}'and  TIMESTAMPDIFF(SECOND, b.create_time, a.pay_time) between 0 and 3600 * 24 * b.return_cycle
    group by 1,2,3,4
)
,ad as (
    select
     a.dt
     ,ifnull(a.country_code,'')                                        country_code
     ,ifnull(b.campaign_id,'')                                         campaign_id
     ,ifnull(a.platform,0)                                             platform
     ,sum(ifnull(dollar_fix * air.rate,dollar_fix) )                   campaign_ad_amt_fix
     ,sum(if(a.dt = b.dt,ifnull(dollar_fix * air.rate,dollar_fix),0))  new_ad_income_fix
    from (
       select * , if(app_version in ('1.0.9','1.1.0') ,ecpm/1000000,ecpm)  dollar_fix
       from  (
                select  *
                    ,get_json_object(event_extra,'$.ecpm')       ecpm
                    ,get_json_object(event_extra,'$.ad_unit_id') ad_unit_id
                    ,row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) rnk
                from dwd.dwd_flow_app_event_all_view  a
                where a.dt = '${date_var}' and a.event_name =  'ad_revenue'
        )  t
        where rnk = 1
    ) a  
    join campaign_match  b                            on  a.user_id = b.user_id and a.server_time between b.create_time and b.create_time2
    left join dim.dim_admob_amt_fix_rate_info   air   on  a.dt = air.dt and  ifnull(a.country_code,'') = ifnull(air.country_code,'') and a.ad_unit_id = air.ad_unit
    where   TIMESTAMPDIFF(SECOND, b.create_time, a.server_time) between 0 and 3600 * 24 * b.return_cycle
    group by 1,2,3,4
)
,pay as (
    select
    dt
    ,ifnull(a.country_code,'')    country_code
    ,ifnull(a.campaign_id,'')     campaign_id
    ,ifnull(a.platform,0)         platform

    ,sum(all_income_fix_amt)                                                                          all_income_fix
    ,sum(order_amt)                                                                                   all_order
    ,sum(subscription_amt)                                                                            all_subscription
    ,sum(ad_amt_fix)                                                                                  all_ad_income_fix
    
    from ads.ads_wide_user_order_subscrible_ad_1d  a
    left join dim.dim_mg_campaign_info_view        b  on a.campaign_id = b.campaign_id
    where dt = '${date_var}'and lower(b.channel) = 'cps'
    group by  1,2,3,4
)

,user as (
    select
    a.dt
    ,ifnull(upper(b.country_code),'')    country_code
    ,ifnull(a.campaign_id,'')     campaign_id
    ,ifnull(b.platform,0)         platform
    ,count(distinct a.user_id)   new_user_count
    from campaign_match  a
    left join dim.dim_user_account_view        b  on a.user_id = b.user_id
    where a.dt = '${date_var}'
    group by  1,2,3,4
)

,refund as (

    select 
        dt
        ,country_code
        ,campaign_id
        ,platform
        ,abs(sum(pay_net_amt))   all_refund_amt
    from  (
        select 
            dt
            ,ifnull(a.country_code,'')    country_code
            ,ifnull(a.campaign_id,'')     campaign_id
            ,ifnull(a.platform,0)         platform
            ,sum(a.pay_net_amt)           pay_net_amt
        from  dwm.dwm_trade_user_order_1d              a
        left join dim.dim_mg_campaign_info_view        b  on a.campaign_id = b.campaign_id
        where dt = '${date_var}'and lower(b.channel) = 'cps' and order_status in (4,5)
        group by 1,2,3,4

        union all 

        select 
            dt
            ,ifnull(a.country_code,'')    country_code
            ,ifnull(a.campaign_id,'')     campaign_id
            ,ifnull(a.platform,0)         platform
            ,sum(a.pay_net_amt)           pay_net_amt
        from  dwm.dwm_trade_user_subscribe_1d          a
        left join dim.dim_mg_campaign_info_view        b  on a.campaign_id = b.campaign_id
        where dt = '${date_var}'and lower(b.channel) = 'cps' and  status in (4,5)
        group by 1,2,3,4
    ) t group by  1,2,3,4
)

select
    '${date_var}' dt
    ,COALESCE(t1.country_code,t2.country_code,t3.country_code,t4.country_code,t5.country_code,t7.country_code,'')        country_code
    ,COALESCE(t1.campaign_id ,t2.campaign_id ,t3.campaign_id ,t4.campaign_id ,t5.campaign_id ,t7.campaign_id ,'')        campaign_id
    ,COALESCE(t1.platform    ,t2.platform    ,t3.platform    ,t4.platform    ,t5.platform    ,t7.platform,0)             platform
    ,max(t5.new_user_count)                                                                                              new_user_count
    ,bitmap_union_count(bitmap_or(ifnull(t1.new_order_unt,bitmap_empty()),ifnull(t2.new_subscription_unt,bitmap_empty())))    new_user_pay_count
    ,ifnull(max(t1.new_user_order),0) + ifnull(max(t2.new_user_subscription),0)                                          new_user_income_fix
    ,max(t1.new_user_order)                                                                                              new_user_order
    ,max(t2.new_user_subscription)                                                                                       new_user_subscription
    ,max(t3.new_ad_income_fix)                                                                                           new_ad_income_fix
    ,max(t7.all_refund_amt)                                                                                              new_user_refund_subscription
    ,max(t4.all_income_fix)                                                                                              all_income_fix
    ,max(t4.all_order)                                                                                                   all_order
    ,max(t4.all_subscription)                                                                                            all_subscription
    ,max(t4.all_ad_income_fix)                                                                                           all_ad_income_fix
    ,ifnull(max(t1.campaign_order),0) + ifnull(max(t2.campaign_subscription),0)                                          campaign_all_income_fix
    ,max(t1.campaign_order)                                                                                              campaign_order
    ,max(t2.campaign_subscription)                                                                                       campaign_subscription
    ,max(t3.campaign_ad_amt_fix)                                                                                         campaign_ad_amt_fix
    ,now()                                                                                                               update_time
from       order_tb      t1
full join  subscription  t2  on   t1.dt = t2.dt  and   t1.country_code = t2.country_code   and t1.campaign_id = t2.campaign_id and t1.platform = t2.platform
full join  ad            t3  on   t1.dt = t3.dt  and   t1.country_code = t3.country_code   and t1.campaign_id = t3.campaign_id and t1.platform = t3.platform
full join  pay           t4  on   t1.dt = t4.dt  and   t1.country_code = t4.country_code   and t1.campaign_id = t4.campaign_id and t1.platform = t4.platform
full join  user          t5  on   t1.dt = t5.dt  and   t1.country_code = t5.country_code   and t1.campaign_id = t5.campaign_id and t1.platform = t5.platform
full join  refund        t7  on   t1.dt = t7.dt  and   t1.country_code = t7.country_code   and t1.campaign_id = t7.campaign_id and t1.platform = t7.platform
group by 1,2,3,4






/*

CREATE TABLE `ads_bi_campaign_pay_1d_new` (
  `dt` date NOT NULL COMMENT "日期",
  `country_code` varchar(10) NOT NULL COMMENT "投放国家",
  `campaign_id` varchar(100) NOT NULL COMMENT "推广系列Id",
  `platform` bigint(20) NOT NULL COMMENT "平台 1-安卓 2-ios",
  `new_user_count` bigint(20) NULL COMMENT "新增用户数",
  `new_user_pay_count` bigint(20) NULL COMMENT "新增充值用户数",
  `new_user_income_fix` decimal(20, 6) NULL COMMENT "新用户收入（修正后）",
  `new_user_order` decimal(20, 6) NULL COMMENT "新用户内购收入",
  `new_user_subscription` decimal(20, 6) NULL COMMENT "新用户订阅收入",
  `new_ad_income_fix` decimal(20, 6) NULL COMMENT "新用户广告收入（修正后）",
  `new_user_refund_subscription` decimal(20, 6) NULL COMMENT "新用户退款金额",
  `all_income_fix` decimal(20, 6) NULL COMMENT "总收入（修正后）",
  `all_order` decimal(20, 6) NULL COMMENT "内购收入",
  `all_subscription` decimal(20, 6) NULL COMMENT "订阅收入",
  `all_ad_income_fix` decimal(20, 6) NULL COMMENT "广告总收入（修正后）",
  `campaign_all_income_fix` decimal(38, 9) NULL COMMENT "归属收入",
  `campaign_order` decimal(38, 9) NULL COMMENT "归属内购收入",
  `campaign_subscription` decimal(38, 9) NULL COMMENT "归属订阅收入",
  `campaign_ad_amt_fix` decimal(38, 9) NULL COMMENT "归属广告收入",
  `update_time` datetime NULL COMMENT "更新时间"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `country_code`, `campaign_id`, `platform`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `country_code`, `campaign_id`, `platform`) BUCKETS 6



*/

