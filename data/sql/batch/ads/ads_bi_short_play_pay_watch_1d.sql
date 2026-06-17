/*
CREATE TABLE ads.ads_bi_short_play_pay_watch_1d(
  md5_key                     string COMMENT "",
  platform                      string COMMENT '手机系统（androidios)', 
  country_code                  string COMMENT '国家代码', 
  user_type                     string COMMENT '新老客', 
  flag                          string COMMENT '类型', 
  cnt                           bigint COMMENT '续订次数或者内购次数', 
  short_play_cnt                bigint COMMENT '看剧部数', 
  episode_cnt                   bigint COMMENT '看剧集数', 

  later_watch_days_3_cnt        bigint COMMENT '之后3天内看剧天数', 
  later_watch_short_play_3_cnt  bigint COMMENT '之后3天内看剧部数', 

  later_watch_days_7_cnt        bigint COMMENT '之后7天内真看剧部数', 
  later_watch_short_play_7_cnt  bigint COMMENT '之后7天内看剧天数', 

  unt                           bigint COMMENT '人数'
)
COMMENT '付费看剧'
PARTITIONED BY ( 
  dt string)
stored as orcfile

*/


insert overwrite table ads.ads_bi_short_play_pay_watch_1d PARTITION(dt = '${date_var}')

with source_table as (

    select 
        coalesce(a.user_id,b.user_id)                   user_id
        ,coalesce(a.platform,b.platform)                platform
        ,coalesce(a.country_code,b.country_code)        country_code
        ,coalesce(a.user_type,b.user_type)              user_type
        ,case when a.user_id is not  null and b.user_id is not null    then '内购又订阅'
              when b.user_id is      null                              then '仅内购' 
              when a.user_id is      null and b.first_subscription = 0 then '续订'
              when a.user_id is      null and b.first_subscription = 1 then '非续订'
              else null          end                    flag
       ,coalesce(max(a.order_cnt),0) + coalesce(max(b.renewal_count),0)    cnt   

    from  (
          select 
              t1.user_id
              ,t1.platform
              ,t1.reg_country_code country_code
              ,if(t1.reg_days =0,'新','老') user_type
              ,sum(pay_cnt)    order_cnt
          from dwm.dwm_trade_user_order_1d t1 
          where t1.dt = '${date_var}' and t1.order_status in (2 ,5)
          group by 1,2,3,4
    ) a 
    full join 
    (
          select 
              t1.user_id
              ,t1.platform
              ,t1.country_code
              ,if(t2.dt  = '${date_var}','新','老')   user_type
              ,if(t1.first_subscription = 1, 1 ,0)      first_subscription
              ,t3.renewal_count                    renewal_count
          from dwd.dwd_trade_subscription_user_view  t1
          left join  dim.dim_user_account_view       t2  on    t1.user_id = t2.user_id 
          left join  dwd.dwd_trade_subscription_user_view  t3 on (t1.first_subscription_order_no =  t3.order_no) 
          where t1.dt = '${date_var}' and t1.status in (1, 2 ,5)
          group by 1,2,3,4,5,6
    ) b on a.user_id = b.user_id and a.platform = b.platform and a.country_code = b.country_code
    group by 1,2,3,4,5

)

,reel_play as (
  select 
    user_id
    ,count(distinct short_play_code)                         short_play_cnt
    ,count(distinct concat_ws('-',short_play_code,episode))  episode_cnt
  from dwm.dwm_watch_user_reel_play_1d
  where dt = '${date_var}'
  group by 1
)

,reel_play3 as (
  select 
    user_id
    ,count(distinct dt)                                      days_cnt
    ,count(distinct short_play_code)                         short_play_cnt
  from dwm.dwm_watch_user_reel_play_1d
  where dt between date_add('${date_var}',1) and date_add('${date_var}',3)
  group by 1
)

,reel_play7 as (
  select 
    user_id
    ,count(distinct dt)                                      days_cnt
    ,count(distinct short_play_code)                         short_play_cnt
  from dwm.dwm_watch_user_reel_play_1d
  where dt between date_add('${date_var}',1) and date_add('${date_var}',7)
  group by 1
)


select 
    md5(concat_ws('-',t1.platform,t1.country_code,t1.user_type,t1.flag,t1.cnt,t2.short_play_cnt,t2.episode_cnt,t3.days_cnt,t3.short_play_cnt,t4.days_cnt,t4.short_play_cnt)) md5_key
    ,t1.platform
    ,t1.country_code
    ,t1.user_type
    ,t1.flag
    ,t1.cnt
    ,t2.short_play_cnt
    ,t2.episode_cnt

    ,t3.days_cnt                       later_watch_days_3_cnt
    ,t3.short_play_cnt                 later_watch_short_play_3_cnt
    
    ,t4.days_cnt                       later_watch_days_7_cnt
    ,t4.short_play_cnt                 later_watch_short_play_7_cnt
    
    ,count(distinct t1.user_id)             unt

from source_table    t1 
left join reel_play  t2 on t1.user_id = t2.user_id
left join reel_play3 t3 on t1.user_id = t3.user_id
left join reel_play7 t4 on t1.user_id = t4.user_id  
group by 1,2,3,4,5,6,7,8,9,10,11,12