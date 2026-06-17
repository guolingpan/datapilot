/*
CREATE TABLE ads.ads_bi_short_play_unlock_1d(
  `md5_key`                     string COMMENT "",
  online                        string COMMENT '是否在期', 
  platform                      string COMMENT '手机系统（androidios)', 
  country_code                  string COMMENT '国家代码', 
  user_type                     string COMMENT '新老客', 
  flag                          string COMMENT '类型', 
  short_play_cnt                bigint COMMENT '解锁部数', 
  episode_cnt                   bigint COMMENT '总解锁次数', 
  sum_spend                     decimal(20,6) COMMENT '解锁消耗', 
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
COMMENT '解锁频次'
PARTITIONED BY ( 
  dt string)
stored as orcfile

*/


insert overwrite table ads.ads_bi_short_play_unlock_1d PARTITION(dt = '${date_var}')

with source_table as (

    SELECT 
        '看剧' as flag, 
        dt,
        user_id,
        platform,
        country_code,
        CASE WHEN reg_days = 0 THEN '新客' ELSE '老客' END  AS user_type,
        COUNT(DISTINCT short_play_code)                    AS short_play_cnt,
        COUNT(distinct concat(short_play_code,episode))    AS episode_cnt,
        null as sum_spend
    FROM dwm.dwm_watch_user_reel_play_1d
    WHERE dt  between '${date_var}'   and date(date_add('${date_var}',3))
    GROUP BY 1,2,3,4,5,6

    union all 

    SELECT 
        'bonus' as flag,
        dt,
        user_id,
        platform,
        country_code,
        CASE WHEN reg_days = 0 THEN '新客' ELSE '老客' END AS user_type,
        COUNT(DISTINCT short_play_code) AS short_play_cnt,
        COUNT(distinct concat(short_play_code,episode)) AS cnt,
        sum(bonus) as sum_spend
    FROM dwm.dwm_csum_user_episode_unlock_success_1d
    WHERE dt  between '${date_var}'   and date(date_add('${date_var}',3))
    and bonus >0
    GROUP BY 1,2,3,4,5,6

   union all 

    SELECT 
        'coins' as flag,
        dt,
        user_id,
        platform,
        country_code,
        CASE WHEN reg_days = 0 THEN '新客' ELSE '老客' END AS user_type,
        COUNT(DISTINCT short_play_code) AS short_play_cnt,
        COUNT(distinct concat(short_play_code,episode)) AS cnt,
        sum(coins) as sum_spend
    FROM dwm.dwm_csum_user_episode_unlock_success_1d
    WHERE dt  between '${date_var}'   and date(date_add('${date_var}',3))
    and coins >0
    GROUP BY 1,2,3,4,5,6         

   union all 

    SELECT  
        '广告'  as flag,
        a.dt,
        a.user_id,
        a.platform,
        a.country_code,
        CASE WHEN a.reg_days = 0 THEN '新客' ELSE '老客' END AS user_type,
        COUNT(DISTINCT a.short_play_code) AS short_play_cnt,
        COUNT(distinct concat(a.short_play_code,a.episode)) AS cnt,
        sum(b.ecpm) as sum_spend
    FROM dwm.dwm_csum_user_episode_unlock_ad_success_1d a 
    LEFT join (
        select 
            dt,user_id,platform,country_code,sum(ecpm) ecpm
        from  dwm.dwm_ad_user_ad_revenue_1d
        WHERE dt  = '${date_var}'  and  ad_placement in ('ads_unlock','continuous_ad_pop','continuous_ad_retention_pop','ads_retention_popup','unlock_choose_popup')
        group by 1,2,3,4
    ) b on   a.dt = b.dt and  a.user_id = b.user_id and a.platform = b.platform and a.country_code = b.country_code
    WHERE  a.dt  between '${date_var}'   and date(date_add('${date_var}',3))
    GROUP BY 1,2,3,4,5,6

)


select 
    md5(concat_ws('-',if(d.user_id is null,'非会员','会员'),a.platform,a.country_code,a.user_type,a.flag,a.short_play_cnt,a.episode_cnt,b.later_unlock_cnt    )) md5_key
    ,if(d.user_id is null,'非会员','会员')  online
    ,a.platform
    ,a.country_code
    ,a.user_type
    ,a.flag
    ,a.short_play_cnt 
    ,a.episode_cnt          
    ,sum(sum_spend)   sum_spend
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
        ,short_play_cnt
        ,episode_cnt
        ,sum_spend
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
left join (
    select distinct user_id
    from  dwm.dwm_trade_user_online_subscribe_1d
    where dt = '${date_var}'
) d on a.user_id = d.user_id 
group by 1,2,3,4,5,6,7,8,10