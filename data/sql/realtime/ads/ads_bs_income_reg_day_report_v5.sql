

-- tmp1


insert overwrite ads.ads_bs_income_reg_day_report_v5 PARTITION(dt='${date_var}')
SELECT
    a.dt
    ,ifnull(b.dt,'')                                                             reg_date
    ,ifnull(a.country_code,'')                                                   country_code
    ,ifnull(a.campaign_id_v5,'')                                                 campaign_id_v5
    ,ifnull(a.platform,0)                                                        platform
    ,ifnull(sum(a.all_income_amt),0)                                             all_income
    ,ifnull(sum(a.order_amt),0) + ifnull(sum(a.subscription_amt),0)              all_pay
    ,ifnull(sum(a.ad_amt),0)                                                     all_ad_income
    ,datediff(a.dt,b.dt)                                                         days
    ,'2024-09-09 10:11:10'                                                       create_time
    ,now()                                                                       update_time
    ,ifnull(sum(a.order_amt),0)                                                  all_order
    ,ifnull(sum(a.subscription_amt),0)                                           all_subscription
    ,ifnull(sum(a.subscription_net_amt),0)                                       all_subscription_net
    ,count(DISTINCT if(a.order_cnt        > 0,a.user_id,null))               order_user_count
    ,count(DISTINCT if(a.subscription_cnt > 0,a.user_id,null))               subscription_user_count
    ,ifnull(sum(a.all_income_fix_amt),0)                                         all_income_fix
    ,ifnull(sum(a.ad_amt_fix),0)                                                 all_ad_income_fix
    ,ifnull(sum(a.order_net_amt),0)                                              pay_net_amt
from ads.ads_wide_user_order_subscrible_ad_v5_1d a
left join (
    select dt,user_id,match_id
    from ads.ads_wide_user_create_v5_1d
    where dt <= '${date_var}'
    qualify row_number() over(PARTITION by ifnull(user_id,match_id) order by dt desc )   = 1
) b on a.user_id = ifnull(b.user_id,b.match_id)
where a.dt = '${date_var}'
GROUP BY 1,2,3,4,5,9



/*


CREATE TABLE ads.`ads_bs_income_reg_day_report_v5` (
  `dt` date NULL COMMENT "统计日期",
  `reg_date` varchar(11) NULL COMMENT "注册日期",
  `country_code` varchar(10) NULL COMMENT "投放国家",
  `campaign_id_v5` varchar(50) NULL COMMENT "推广系列Id",
  `platform` bigint(20) NULL COMMENT "平台 1-安卓 2-ios",
  `all_income` double NULL COMMENT "总收入",
  `all_pay` double NULL COMMENT "内购总收入",
  `all_ad_income` double NULL COMMENT "广告总收入",
  `days` bigint(20) NULL COMMENT "注册日期和统计日期差值",
  `create_time` datetime NULL COMMENT "创建时间",
  `update_time` datetime NULL COMMENT "更新时间",
  `all_order` double NULL COMMENT "内购收入",
  `all_subscription` double NULL COMMENT "订阅收入",
  `all_subscription_net` double NULL COMMENT "订阅净收入",
  `order_user_count` bigint(20) NULL COMMENT "内购用户数",
  `subscription_user_count` bigint(20) NULL COMMENT "订阅用户数",
  `all_income_fix` double NULL COMMENT "总收入（修正后）",
  `all_ad_income_fix` double NULL COMMENT "广告总收入（修正后）",
  `pay_net_amt` double NULL COMMENT "内购净收入"
) ENGINE=OLAP
DUPLICATE KEY(`dt`, `reg_date`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY RANDOM BUCKETS 5

*/