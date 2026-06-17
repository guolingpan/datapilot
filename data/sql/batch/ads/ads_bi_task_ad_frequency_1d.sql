/*
CREATE TABLE ads.ads_bi_task_ad_frequency_1d(
  `md5_key`                     string COMMENT "",
  platform                      string COMMENT '手机系统（androidios)', 
  country_code                  string COMMENT '国家代码', 
  user_type                     string COMMENT '新老客', 
  flag                          string COMMENT '类型', 
  ad_cnt                        bigint COMMENT '广告次数', 
  later_unlock_cnt              bigint COMMENT '之后3天内解锁天数', 
  unt                           bigint COMMENT '人数', 
  pay_unt                       bigint COMMENT '付费人数', 
  order_unt                     bigint COMMENT '内购人数', 
  first_subscription_unt        bigint COMMENT '非续费的订阅人数', 
  renew_subscription_unt        bigint COMMENT '续费人数', 
  pay_amt                       decimal(20,6) COMMENT '付费金额', 
  order_amt                     decimal(20,6) COMMENT '内购金额', 
  fst_subscrible_amt            decimal(20,6) COMMENT '非续费的订阅金额', 
  renew_subscrible_amt          decimal(20,6) COMMENT '续费金额'
)
COMMENT '任务中心广告次数'
PARTITIONED BY ( 
  dt string)
stored as orcfile

*/


insert overwrite table ads.ads_bi_task_ad_frequency_1d PARTITION(dt = '${date_var}')

with source_table as (

    SELECT
        dt,
        user_id,
        platform,
        country_code,
        CASE WHEN reg_days = 0 THEN '新客' ELSE '老客' END AS user_type,
        case when ad_placement = 'daily_reward' then '每日任务'
            when ad_placement = 'check_in_double' then '每日签到'
            when ad_placement in ('continuous_ad_pop', 'ads_unlock','unlock_choose_popup') then '解锁页'
            when ad_placement in ('ads_retention_popup','continuous_ad_retention_pop') then '挽留'
            end as flag,
        sum(revenue_cnt) as ad_cnt
    FROM dwm.dwm_ad_user_ad_revenue_1d
    WHERE dt = '${date_var}'
    GROUP BY 1,2,3,4,5,6
)


select 
    md5(concat_ws('-',a.platform,a.country_code,a.user_type,a.flag,a.ad_cnt,b.later_unlock_cnt)) md5_key
    ,a.platform
    ,a.country_code
    ,a.user_type
    ,a.flag
    ,a.ad_cnt     
    ,b.later_unlock_cnt
    ,count(distinct a.user_id)      unt
    ,count(distinct if(is_pay_user = 1  ,a.user_id,null)) pay_unt
    ,count(distinct if(is_order_user = 1,a.user_id,null)) order_unt
    ,count(distinct if(fst_subscrible_amt   > 0,a.user_id,null)) first_subscription_unt
    ,count(distinct if(renew_subscrible_amt > 0,a.user_id,null)) renew_subscription_unt

    ,sum(pay_amt)                  pay_amt
    ,sum(order_amt)                order_amt
    ,sum(fst_subscrible_amt)       fst_subscrible_amt
    ,sum(renew_subscrible_amt)     renew_subscrible_amt
from (
    select 
        flag
        ,dt
        ,user_id
        ,platform
        ,country_code
        ,user_type
        ,ad_cnt
    from source_table
    where dt = '${date_var}'
) a
left join (
    select 
        flag
        ,user_id
        ,count(distinct dt)   later_unlock_cnt
    from source_table
    where dt between date(date_add('${date_var}',1))   and date(date_add('${date_var}',3))
    group by 1,2
) b  on a.flag = b.flag and  a.user_id = b.user_id
left join (

    select 
        t1.user_id
        ,max(if(is_order_user = 1 or is_subscription_user = 1,1,0)) is_pay_user
        ,max(is_order_user)                                         is_order_user

        ,ifnull(sum(subscription_amt),0) + ifnull(sum(order_amt),0) pay_amt
        ,ifnull(sum(order_amt),0)                                   order_amt
        ,ifnull(sum(t2.fst_subscrible_amt),0)                       fst_subscrible_amt
        ,ifnull(sum(t2.renew_subscrible_amt),0)                     renew_subscrible_amt

    from ads.ads_wide_user_order_subscrible_ad_1d   t1 
    left join (
        select 
            user_id
            ,sum(if(first_subscription =  1,pay_amt,0))  fst_subscrible_amt
            ,sum(if(first_subscription <> 1,pay_amt,0))  renew_subscrible_amt
        from dwm.dwm_trade_user_subscribe_1d
        where dt = '${date_var}'
        group by 1
    ) t2 on t1.user_id= t2.user_id
    where dt = '${date_var}'
    group by 1


) c on a.user_id = c.user_id
group by 1,2,3,4,5,6,7