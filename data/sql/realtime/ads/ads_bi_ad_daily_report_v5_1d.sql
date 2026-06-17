/*


CREATE TABLE `ads_bi_ad_daily_report_v5_1d` (
  `dt` date NOT NULL COMMENT "日期",
  `campaign_id_v5` varchar(100) NOT NULL COMMENT "推广系列Id",
  `ad_id` varchar(100) NOT NULL COMMENT "广告id",
  `all_pay` decimal(20, 6) NULL COMMENT "内购总收入",
  `all_order` decimal(20, 6) NULL COMMENT "内购收入",
  `all_subscription` decimal(20, 6) NULL COMMENT "订阅收入",
  `new_user_pay` decimal(20, 6) NULL COMMENT "新用户内购收入",
  `new_user_order` decimal(20, 6) NULL COMMENT "新用户内购收入",
  `new_user_subscription` decimal(20, 6) NULL COMMENT "新用户订阅收入",
  `pay_user_count` bigint(20) NULL COMMENT "充值用户数",
  `order_user_count` bigint(20) NULL COMMENT "内购用户数",
  `subscription_user_count` bigint(20) NULL COMMENT "订阅用户数",
  `new_user_pay_count` bigint(20) NULL COMMENT "新增充值用户数",
  `new_user_order_count` bigint(20) NULL COMMENT "新增内购用户数",
  `new_user_subscription_count` bigint(20) NULL COMMENT "新增用订阅户数",
  `all_subscription_net` decimal(20, 6) NULL COMMENT "订阅净收入",
  `new_user_subscription_net` decimal(20, 6) NULL COMMENT "新用户订阅净收入",
  `pay_net_amt` decimal(20, 6) NULL COMMENT "内购净收入",
  `new_user_pay_net_amt` decimal(20, 6) NULL COMMENT "日新增用户的内购净收入",
  `all_ad_income` decimal(20, 6) NULL COMMENT "广告总收入",
  `all_ad_income_fix` decimal(20, 6) NULL COMMENT "广告总收入（修正后）",
  `user_ad_count` bigint(20) NULL COMMENT "广告用户数",
  `new_ad_income` decimal(20, 6) NULL COMMENT "新用户广告收入",
  `new_ad_income_fix` decimal(20, 6) NULL COMMENT "新用户广告收入（修正后）",
  `new_user_ad_count` bigint(20) NULL COMMENT "新增广告用户数",
  `all_income` decimal(20, 6) NULL COMMENT "总收入",
  `all_income_fix` decimal(20, 6) NULL COMMENT "总收入（修正后）",
  `new_user_income` decimal(20, 6) NULL COMMENT "新用户收入",
  `new_user_income_fix` decimal(20, 6) NULL COMMENT "新用户收入（修正后）",
  `new_user_count` bigint(20) NULL COMMENT "新增用户数",
  `pv` bigint(20) NULL COMMENT "落地页PV",
  `button_clicks` bigint(20) NULL COMMENT "按钮点击次数",
  `spend` decimal(20, 6) NULL COMMENT "总消耗",
  `clicks` varchar(65533) NULL COMMENT "",
  `impressions` varchar(65533) NULL COMMENT "",
  `ad_group_id` varchar(100) NULL COMMENT "广告组id",
  `ad_group_name` varchar(65533) NULL COMMENT "广告组名称",
  `ad_name` varchar(65533) NULL COMMENT "广告名称",
  `utm_source` varchar(100) NULL COMMENT "渠道"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `campaign_id_v5`, `ad_id`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `campaign_id_v5`, `ad_id`) BUCKETS 3



*/


insert overwrite ads.ads_bi_ad_daily_report_1d PARTITION(dt='${date_var}')

with pay_info as (

            select
                ifnull(a.campaign_id_v5,'')  campaign_id_v5
                ,ifnull(b.ad_id,'')       ad_id
                ,ifnull(sum(order_amt),0) + ifnull(sum(subscription_amt),0)  all_pay
                ,sum(order_amt)                                              all_order
                ,sum(subscription_amt)                                       all_subscription

                ,ifnull(sum(new_user_order_amt),0) + ifnull(sum(new_user_subscription_amt),0)  new_user_pay
                ,sum(new_user_order_amt)                                              new_user_order
                ,sum(new_user_subscription_amt)                                       new_user_subscription

                ,count(distinct if(is_order_user = 1  or is_subscription_user = 1,a.user_id,null)) pay_user_count
                ,count(distinct if(is_order_user = 1 ,a.user_id,null)) order_user_count
                ,count(distinct if(is_subscription_user = 1 ,a.user_id,null)) subscription_user_count

                ,count(distinct if(is_new_order_user = 1  or is_new_subscription_user = 1,a.user_id,null)) new_user_pay_count
                ,count(distinct if(is_new_order_user = 1 ,a.user_id,null)) new_user_order_count
                ,count(distinct if(is_new_subscription_user = 1 ,a.user_id,null)) new_user_subscription_count

                ,sum(subscription_net_amt)                                       all_subscription_net
                ,sum(new_user_subscription_net_amt)                              new_user_subscription_net
                ,ifnull(sum(order_net_amt),0)   +  ifnull(sum(subscription_net_amt),0)      pay_net_amt
                ,ifnull(sum(new_user_order_net_amt),0)   +  ifnull(sum(new_user_subscription_net_amt),0)      new_user_pay_net_amt

                ,sum(ad_amt)                                        all_ad_income
                ,sum(ad_amt_fix)                                    all_ad_income_fix
                ,count(distinct if(is_ad_user = 1,a.user_id, null)) user_ad_count
                ,sum(new_user_ad_amt)                               new_ad_income
                ,sum(new_user_ad_amt_fix)                           new_ad_income_fix
                ,count(distinct if(is_new_ad_user = 1,a.user_id, null)) new_user_ad_count

                ,ifnull(sum(order_amt),0) + ifnull(sum(subscription_amt),0) + ifnull(sum(ad_amt),0)  all_income
                ,ifnull(sum(order_amt),0) + ifnull(sum(subscription_amt),0) + ifnull(sum(ad_amt_fix),0)  all_income_fix


                ,ifnull(sum(new_user_order_amt),0) + ifnull(sum(new_user_subscription_amt),0) + ifnull(sum(new_user_ad_amt),0)  new_user_income
                ,ifnull(sum(new_user_order_amt),0) + ifnull(sum(new_user_subscription_amt),0) + ifnull(sum(new_user_ad_amt_fix),0)  new_user_income_fix

            from  ads.`ads_wide_user_order_subscrible_ad_v5_1d`  a
            left join dwd.dwd_ad_bs_ad_match_view             b on a.ad_match_id= b.id
            where a.dt =  '${date_var}'
            group by 1,2
)


,user_info  as (
    select
     ifnull(campaign_id_v5,'') campaign_id_v5
     ,ifnull(ad_id,'')      ad_id
     ,count(distinct user_id) new_user_count
    from  (
        select
            user_id
            ,max(campaign_id_v5)   campaign_id_v5
            ,max(ad_id)         ad_id
        from  (
            select user_id, campaign_id_v5, ad_id from dwd.dwd_ad_bs_ad_match_view where dt = '${date_var}' and  is_valid_report_v3 = 1
            union all
            select user_id, null,null          from dim.dim_user_account_view   where dt = '${date_var}'
        ) t
        group by 1
    ) w
    group by 1,2
)


,click_info  as
(
    select
        ifnull(t.campaign_id_v5,'') as campaign_id_v5,
        ifnull(ad_id,'')         as ad_id,
        count(if(event_type=1 , 1,null)) as pv,
        count(if(event_type=2 , 1,null)) as button_clicks
    from dwd.dwd_ad_mg_click_ad_lp_view t
    where t.dt = '${date_var}'
    group by 1,2
)


,material_info  as
(
    select
        ifnull(campaign_id_v5,'')                             campaign_id_v5
        ,ifnull(ad_id,'')                                     ad_id
        ,sum(spend)                                           spend
        ,sum(clicks)                                          clicks
        ,sum(impressions)                                     impressions
    from dwd.dwd_ad_mg_material_daily_report_view w1
    where start_time_day = '${date_var}'
    group by 1,2
)

select
'${date_var}' dt
,t.*
,ad.ad_group_id
,ad.ad_group_name
,ad.ad_name
,ad.media_type  utm_source
from  (
    select
        coalesce(t1.campaign_id_v5,t2.campaign_id_v5,t3.campaign_id_v5,t4.campaign_id_v5,'')  campaign_id_v5
        ,coalesce(t1.ad_id,t2.ad_id,t3.ad_id,t4.ad_id,'')                   ad_id
        ,max(t1.all_pay)                                        all_pay
        ,max(t1.all_order)                                      all_order
        ,max(t1.all_subscription)                               all_subscription
        ,max(t1.new_user_pay)                                   new_user_pay
        ,max(t1.new_user_order)                                 new_user_order
        ,max(t1.new_user_subscription)                          new_user_subscription
        ,max(t1.pay_user_count)                                 pay_user_count
        ,max(t1.order_user_count)                               order_user_count
        ,max(t1.subscription_user_count)                        subscription_user_count
        ,max(t1.new_user_pay_count)                             new_user_pay_count
        ,max(t1.new_user_order_count)                           new_user_order_count
        ,max(t1.new_user_subscription_count)                    new_user_subscription_count
        ,max(t1.all_subscription_net)                           all_subscription_net
        ,max(t1.new_user_subscription_net)                      new_user_subscription_net
        ,max(t1.pay_net_amt)                                    pay_net_amt
        ,max(t1.new_user_pay_net_amt)                           new_user_pay_net_amt
        ,max(t1.all_ad_income)                                  all_ad_income
        ,max(t1.all_ad_income_fix)                              all_ad_income_fix
        ,max(t1.user_ad_count)                                  user_ad_count
        ,max(t1.new_ad_income)                                  new_ad_income
        ,max(t1.new_ad_income_fix)                              new_ad_income_fix
        ,max(t1.new_user_ad_count)                              new_user_ad_count
        ,max(t1.all_income)                                     all_income
        ,max(t1.all_income_fix)                                 all_income_fix
        ,max(t1.new_user_income)                                new_user_income
        ,max(t1.new_user_income_fix)                            new_user_income_fix
        ,max(t2.new_user_count)                                 new_user_count
        ,max(t3.pv)                                             pv
        ,max(t3.button_clicks)                                  button_clicks
        ,max(spend)                                            spend
        ,max(clicks)                                           clicks
        ,max(impressions)                                      impressions


    from pay_info           t1
    full join user_info     t2  on t1.campaign_id_v5 = t2.campaign_id_v5 and t1.ad_id = t2.ad_id
    full join click_info    t3  on t1.campaign_id_v5 = t3.campaign_id_v5 and t1.ad_id = t3.ad_id
    full join material_info t4  on t1.campaign_id_v5 = t4.campaign_id_v5 and t1.ad_id = t4.ad_id
    group by 1,2
) t
left join dim.dim_mg_video_ad_view ad  on t.campaign_id_v5 = ad.campaign_id_v5 and  t.ad_id = ad.ad_id
