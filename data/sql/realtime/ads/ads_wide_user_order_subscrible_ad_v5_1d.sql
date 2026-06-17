/*
CREATE TABLE ads.`ads_wide_user_order_subscrible_ad_v5_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `md5_key` varchar(65533) NOT NULL COMMENT "主键",
  `user_id` int(11) NOT NULL COMMENT "用户id",
  `platform` int(11) NULL COMMENT "手机系统（androidios)",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
  `app_language` varchar(65533) NULL COMMENT "app版本号",
  `campaign_id_v5` string COMMENT  'v5广告系列id',
  `ad_match_id_v5` int(11) COMMENT 'v5归因id',
  `short_play_code` int(11) NULL COMMENT "充值剧code",
  `order_amt` decimal(20, 6) NULL COMMENT "充值金额($)",
  `order_net_amt` decimal(20, 6) NULL COMMENT "充值金额($)",
  `order_cnt` bigint(20) NULL COMMENT "充值次数",
  `refund_order_amt` bigint(20) NULL COMMENT "内购退款金额",
  `refund_order_net_amt` bigint(20) NULL COMMENT "内购净退款金额",
  `refund_order_cnt` bigint(20) NULL COMMENT "内购退款次数",
  `new_user_order_amt` decimal(20, 6) NULL COMMENT "v3新用户充值金额($)",
  `new_user_order_net_amt` decimal(20, 6) NULL COMMENT "v3新用户充值金额($)",
  `new_user_order_cnt` bigint(20) NULL COMMENT "v3新用户充值次数",
  `new_user_refund_order_amt` bigint(20) NULL COMMENT "新用户内购退款金额",
  `new_user_refund_order_net_amt` bigint(20) NULL COMMENT "新用户内购净退款金额",
  `new_user_refund_order_cnt` bigint(20) NULL COMMENT "新用户内购退款次数",
  `subscription_amt` decimal(20, 6) NULL COMMENT "订阅金额($)",
  `subscription_net_amt` decimal(20, 6) NULL COMMENT "订阅net金额($)",
  `subscription_cnt` bigint(20) NULL COMMENT "订阅次数",
  `refund_subscription_amt` bigint(20) NULL COMMENT "订阅退款金额",
  `refund_subscription_net_amt` bigint(20) NULL COMMENT "订阅净退款金额",
  `refund_subscription_cnt` bigint(20) NULL COMMENT "订阅退款次数",
  `new_user_subscription_amt` decimal(20, 6) NULL COMMENT "v3新用户订阅金额($)",
  `new_user_subscription_net_amt` decimal(20, 6) NULL COMMENT "v3新用户订阅net金额($)",
  `new_user_subscription_cnt` bigint(20) NULL COMMENT "v3新用户订阅次数",
  `new_user_refund_subscription_amt` bigint(20) NULL COMMENT "新用户订阅退款金额",
  `new_user_refund_subscription_net_amt` bigint(20) NULL COMMENT "新用户订阅净退款金额",
  `new_user_refund_subscription_cnt` bigint(20) NULL COMMENT "新用户订阅退款次数",
  `ad_amt` decimal(20, 6) NULL COMMENT "广告收益金额($)",
  `ad_amt_fix` decimal(20, 6) NULL COMMENT "广告收益修正金额($)",
  `ad_cnt` bigint(20) NULL COMMENT "广告收益次数",
  `new_user_ad_amt` decimal(20, 6) NULL COMMENT "v3新用户广告收益金额($)",
  `new_user_ad_amt_fix` decimal(20, 6) NULL COMMENT "v3新用户广告收益修正金额($)",
  `new_user_ad_cnt` bigint(20) NULL COMMENT "v3新用户广告收益次数",
  `all_income_amt` decimal(20, 6) NULL COMMENT "总收入($)",
  `all_income_fix_amt` decimal(20, 6) NULL COMMENT "修正总收入($)",
  `new_user_all_income_amt` decimal(20, 6) NULL COMMENT "总收入($)",
  `new_user_all_income_fix` decimal(20, 6) NULL COMMENT "修正总收入($)",
  `is_order_user` int(11) NULL COMMENT "是否内购用户（当日有订阅成功：0、1）",
  `is_subscription_user` int(11) NULL COMMENT "是否订阅用户（当日有内购成功：0、1）",
  `is_ad_user` int(11) NULL COMMENT "是否广告用户（当日有广告收益：0、1）",
  `is_order_refund_user` int(11) NULL COMMENT "是否内购退订用户（当日有退订成功：0、1）",
  `is_subscription_refund_user` int(11) NULL COMMENT "是否订阅退订用户（当日有退订成功：0、1）",
  `is_new_order_user` int(11) NULL COMMENT "是否新内购用户（当日有订阅成功：0、1）",
  `is_new_subscription_user` int(11) NULL COMMENT "是否新订阅用户（当日有内购成功：0、1）",
  `is_new_ad_user` int(11) NULL COMMENT "是否新广告用户（当日有广告收益：0、1）",
  `is_new_order_refund_user` int(11) NULL COMMENT "是否新内购退订用户（当日有退订成功：0、1）",
  `is_new_subscription_refund_user` int(11) NULL COMMENT "是否新订阅退订用户（当日有退订成功：0、1）",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `md5_key`, `user_id`)
COMMENT "用户内购,订阅,广告收入汇总表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 5



*/




insert overwrite ads.ads_wide_user_order_subscrible_ad_v5_1d PARTITION(dt='${date_var}')



with new_user as  (
    select
     '${date_var}' dt
     ,a.user_id
     ,b.user_id match_id
    from  (
        select distinct user_id
        from dim.dim_user_account_view
        where dt='${date_var}'
    ) a
    full join (
        select distinct user_id
        from   dwd.dwd_ad_bs_ad_match_view
        where  dt='${date_var}' and  is_valid_report_v5 = 1
    ) b on a.user_id = b.user_id
)


,order_info as (

    select
    '${date_var}'  dt
    ,md5(concat_ws('-'
        ,coalesce(a.user_id,b.user_id,c.user_id)
        ,coalesce(a.platform,b.platform,c.platform)
        ,coalesce(a.country_code,b.country_code,c.country_code)
        ,coalesce(a.app_version,b.app_version,c.app_version)
        ,coalesce(a.app_language,b.app_language,c.app_language)

        ,coalesce(a.campaign_id_v5,b.campaign_id_v5,c.campaign_id_v5)
        ,coalesce(a.ad_match_id_v5,b.ad_match_id_v5,c.ad_match_id_v5)

        ,coalesce(a.short_play_code,b.short_play_code,c.short_play_code)
        )) as md5_key
    ,coalesce(a.user_id,b.user_id,c.user_id)                        user_id
    ,coalesce(a.platform,b.platform,c.platform)                     platform
    ,coalesce(a.country_code,b.country_code,c.country_code)         country_code
    ,coalesce(a.app_version,b.app_version,c.app_version)            app_version
    ,coalesce(a.app_language,b.app_language,c.app_language)         app_language
    ,coalesce(a.campaign_id_v5,b.campaign_id_v5,c.campaign_id_v5)   campaign_id_v5
    ,coalesce(a.ad_match_id_v5,b.ad_match_id_v5,c.ad_match_id_v5)   ad_match_id_v5

    ,coalesce(a.short_play_code,b.short_play_code,c.short_play_code)  short_play_code

    ,max(a.order_amt) order_amt
    ,max(a.order_net_amt) order_net_amt
    ,max(a.order_cnt) order_cnt

    ,max(a.refund_order_amt) refund_order_amt
    ,max(a.refund_order_net_amt) refund_order_net_amt
    ,max(a.refund_order_cnt) refund_order_cnt

    ,max(a.new_user_order_amt) new_user_order_amt
    ,max(a.new_user_order_net_amt) new_user_order_net_amt
    ,max(a.new_user_order_cnt) new_user_order_cnt

    ,max(a.new_user_refund_order_amt) new_user_refund_order_amt
    ,max(a.new_user_refund_order_net_amt) new_user_refund_order_net_amt
    ,max(a.new_user_refund_order_cnt) new_user_refund_order_cnt

    ,max(b.subscription_amt) subscription_amt
    ,max(b.subscription_net_amt) subscription_net_amt
    ,max(b.subscription_cnt) subscription_cnt

    ,max(b.refund_subscription_amt) refund_subscription_amt
    ,max(b.refund_subscription_net_amt) refund_subscription_net_amt
    ,max(b.refund_subscription_cnt) refund_subscription_cnt

    ,max(b.new_user_subscription_amt) new_user_subscription_amt
    ,max(b.new_user_subscription_net_amt) new_user_subscription_net_amt
    ,max(b.new_user_subscription_cnt) new_user_subscription_cnt

    ,max(b.new_user_refund_subscription_amt) new_user_refund_subscription_amt
    ,max(b.new_user_refund_subscription_net_amt) new_user_refund_subscription_net_amt
    ,max(b.new_user_refund_subscription_cnt) new_user_refund_subscription_cnt

    ,max(c.ad_amt)  ad_amt
    ,max(c.ad_fix_amt)  ad_fix_amt
    ,max(c.ad_cnt)  ad_cnt
    ,max(c.new_user_ad_amt)  new_user_ad_amt
    ,max(c.new_user_ad_fix_amt)  new_user_ad_fix_amt
    ,max(c.new_user_ad_cnt)  new_user_ad_cnt


    from (
        select
            t1.dt
            ,t1.user_id
            ,t1.platform
            ,t1.country_code
            ,t1.app_version
            ,t1.app_language

            ,t1.campaign_id_v5
            ,t1.ad_match_id_v5

            ,t3.short_play_code
            ,sum(pay_amt) order_amt
            ,sum(t1.pay_net_amt)  order_net_amt
            ,sum(pay_cnt) order_cnt

            ,sum(if(order_status = 5,abs(pay_amt),0))       refund_order_amt
            ,sum(if(order_status = 5,abs(pay_net_amt),0))   refund_order_net_amt
            ,sum(if(order_status = 5,pay_cnt,0))            refund_order_cnt

            ,sum(if(t2.dt is not null,pay_amt,0)) new_user_order_amt
            ,sum(if(t2.dt is not null,pay_net_amt,0))  new_user_order_net_amt
            ,sum(if(t2.dt is not null,pay_cnt,0)) new_user_order_cnt

            ,sum(if(t2.dt is not null and order_status = 5,abs(pay_amt),0))       new_user_refund_order_amt
            ,sum(if(t2.dt is not null and order_status = 5,abs(pay_net_amt),0))   new_user_refund_order_net_amt
            ,sum(if(t2.dt is not null and order_status = 5,pay_cnt,0))            new_user_refund_order_cnt

        from dwm.dwm_trade_user_order_1d         t1
        left join new_user                       t2 on t1.user_id          = ifnull(t2.user_id,t2.match_id) and t1.dt = t2.dt
        left join dim.dim_short_play_id_info     t3 on t1.short_play_id    = t3.short_play_id
        where t1.dt = '${date_var}' and order_status in (2 ,5)
        group by 1,2,3,4,5,6,7,8,9
    ) a
    full join (
        select
        t1.`dt`
        ,t1.`user_id`
        ,t1.`platform`
        ,t1.`country_code`
        ,t1.`app_version`
        ,t1.`app_language`
        ,t1.campaign_id_v5
        ,t1.ad_match_id_v5

        ,t1.short_play_code
        ,sum(pay_amt)     subscription_amt
        ,sum(pay_net_amt) subscription_net_amt
        ,sum(pay_cnt)     subscription_cnt

        ,sum(if(status = 5,abs(pay_amt),0))       refund_subscription_amt
        ,sum(if(status = 5,abs(pay_net_amt),0))   refund_subscription_net_amt
        ,sum(if(status = 5,pay_cnt,0))            refund_subscription_cnt

        ,sum(if(t2.dt is not null,pay_amt,0))     new_user_subscription_amt
        ,sum(if(t2.dt is not null,pay_net_amt,0)) new_user_subscription_net_amt
        ,sum(if(t2.dt is not null,pay_cnt,0))     new_user_subscription_cnt

        ,sum(if(t2.dt is not null and status = 5,abs(pay_amt),0))       new_user_refund_subscription_amt
        ,sum(if(t2.dt is not null and status = 5,abs(pay_net_amt),0))   new_user_refund_subscription_net_amt
        ,sum(if(t2.dt is not null and status = 5,pay_cnt,0))            new_user_refund_subscription_cnt

        from dwm.dwm_trade_user_subscribe_1d     t1
        left join new_user                       t2 on t1.user_id = ifnull(t2.user_id,t2.match_id) and t1.dt             = t2.dt
        where t1.dt = '${date_var}'   and t1.status in (1,2,5)
        group by 1,2,3,4,5,6,7,8,9
    ) b on a.dt = b.dt and a.user_id = b.user_id and a.platform = b.platform and a.country_code = b.country_code and a.app_version = b.app_version
                       and a.app_language = b.app_language and a.campaign_id_v5 = b.campaign_id_v5 and a.ad_match_id_v5 = b.ad_match_id_v5 and a.short_play_code = b.short_play_code
    full join (
        select
        t1.dt
        ,t1.user_id
        ,t1.platform
        ,t1.country_code
        ,t1.app_version
        ,t1.app_language

        ,t1.campaign_id_v5
        ,t1.ad_match_id_v5

        ,t1.short_play_code

        ,sum(ecpm) ad_amt
        ,sum(ecpm * ifnull(t2.rate,1)) ad_fix_amt
        ,sum(1) ad_cnt
        ,sum(if(t3.dt is not null,ecpm,0)) new_user_ad_amt
        ,sum(if(t3.dt is not null,ecpm,0) * ifnull(t2.rate,1)) new_user_ad_fix_amt
        ,sum(if(t3.dt is not null,1,0)) new_user_ad_cnt

        from dwm.dwm_ad_user_ad_revenue_1d t1
        left join dim.dim_admob_amt_fix_rate_info t2 on t1.dt = t2.dt and  ifnull(t1.country_code,'') = ifnull(t2.country_code,'') and t1.ad_unit_id = t2.ad_unit
        left join new_user  t3 on t1.user_id = ifnull(t3.user_id,t3.match_id) and t1.dt = t3.dt
        where t1.dt =  '${date_var}'
        group by 1,2,3,4,5,6,7,8,9
    ) c on a.dt = c.dt and a.user_id = c.user_id and a.platform = c.platform and a.country_code = c.country_code and a.app_version = c.app_version
                       and a.app_language = c.app_language and a.campaign_id_v5 = c.campaign_id_v5 and a.ad_match_id_v5 = c.ad_match_id_v5 and a.short_play_code = c.short_play_code
    group by 1,2,3,4,5,6,7,8,9,10


)



select
*
,ifnull(order_amt,0)     + ifnull(subscription_amt,0)   + ifnull(ad_amt,0)
,ifnull(order_amt,0)     + ifnull(subscription_amt,0)   + ifnull(ad_fix_amt,0)
,ifnull(new_user_order_amt,0) + ifnull(new_user_subscription_amt,0) + ifnull(new_user_ad_amt,0)
,ifnull(new_user_order_amt,0) + ifnull(new_user_subscription_amt,0) + ifnull(new_user_ad_fix_amt,0)


,if(sum(order_cnt)                 over(partition by user_id) > 0,1,0)  is_order_user
,if(sum(subscription_cnt)          over(partition by user_id) > 0,1,0)  is_subscription_user
,if(sum(ad_cnt)                    over(partition by user_id) > 0,1,0)  is_ad_user
,if(sum(refund_order_cnt)          over(partition by user_id) > 0,1,0)  is_order_refund_user
,if(sum(refund_subscription_cnt)   over(partition by user_id) > 0,1,0)  is_subscription_refund_user


,if(sum(new_user_order_cnt)                 over(partition by user_id) > 0,1,0)  is_new_order_user
,if(sum(new_user_subscription_cnt)          over(partition by user_id) > 0,1,0)  is_new_subscription_user
,if(sum(new_user_ad_cnt)                    over(partition by user_id) > 0,1,0)  is_new_ad_user
,if(sum(new_user_refund_order_cnt)          over(partition by user_id) > 0,1,0)  is_new_order_refund_user
,if(sum(new_user_refund_subscription_cnt)   over(partition by user_id) > 0,1,0)  is_new_subscription_refund_user


,now() etl
from order_info