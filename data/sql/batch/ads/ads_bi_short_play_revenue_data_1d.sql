
/*

CREATE TABLE ads.`ads_bi_short_play_revenue_data_1d`(

  `short_play_code`           string         comment '短剧CODE' ,
  `user_type`                 string         comment '新/老用户',
  `reel_show_unt`             binary         comment '曝光人数',
  `reel_play_unt`             binary         comment '观看人数',
  `free_reel_play_unt`        binary         comment '免费用户观看数',
  `sub_reel_play_unt`         binary         comment '订阅用户观看数',
  `all_income_fix_amt`        decimal(20,6)  comment '总收入',
  `subscription_amt`          decimal(20,6)  comment '订阅收入',
  `order_amt`                 decimal(20,6)  comment '内购收入',
  `ad_amt_fix`                decimal(20,6)  comment '广告收入',
  `pay_unt`                   binary         comment '支付总人数',
  `coins`                     bigint         comment 'coins回收数',
  `bonus`                     bigint         comment 'bonus回收数',

  `short_play_name`           string         comment '短剧name' ,
  `short_play_name_alias`     string         comment '短剧名称（别名）' ,
  `language_name`             string         comment '语言中文名称' ,
  `short_play_type`           string         comment '短剧类型'
  )
COMMENT '短剧营收数据'
PARTITIONED BY (
  `dt` string)
stored as orcfile


*/






with pay_info as (
    select
        a.short_play_code
        ,if(c.dt =  '${date_var}',1,0)  user_type
        ,sum(a.all_income_fix_amt)     all_income_fix_amt
        ,sum(a.subscription_amt)       subscription_amt
        ,sum(a.order_amt)              order_amt
        ,sum(a.ad_amt_fix)             ad_amt_fix
        ,default.bitmap_agg(if(is_subscription_user = 1 or is_order_user = 1,a.user_id,null))   pay_unt
    from ads.ads_wide_user_order_subscrible_ad_1d  a
    left join dwd.dwd_ad_bs_ad_match_view          b on a.ad_match_id   = b.id
    left join dim.dim_user_account_view            c on a.user_id       = c.user_id
    where a.dt =  '${date_var}'
    group by 1,2
)
,short_info as (

    select
        a.short_play_code
        ,if(a.reg_days = 0,1,0)  user_type
        ,default.bitmap_agg(if(a.event_name =  'reel_show'                            ,a.user_id,null))  reel_show_unt
        ,default.bitmap_agg(if(a.event_name =  'reel_play'                            ,a.user_id,null))  reel_play_unt
        ,default.bitmap_agg(if(a.event_name =  'reel_play' and c.user_id is      null ,a.user_id,null))  free_reel_play_unt
        ,default.bitmap_agg(if(a.event_name =  'reel_play' and b.user_id is not  null ,a.user_id,null))  sub_reel_play_unt
    from (

        select  distinct
         a.user_id,   datediff(a.dt,date(a.u_create_time)) reg_days    ,get_json_object(a.event_extra,'$.reel_id') as short_play_code,  'reel_show' event_name
        from dwd.dwd_flow_app_event_all_user a
        inner join dim.dim_user_account_view b on a.user_id=b.user_id
        where a.event_name = 'reel_show' and  a.dt =  '${date_var}' and a.u_device_id is not null
        union all
        select distinct user_id,reg_days,short_play_code,'reel_play' event_name
        from dwm.dwm_watch_user_reel_play_1d where dt =  '${date_var}'
    ) a
    left join (
        select distinct user_id
        from  dwm.dwm_trade_user_online_subscribe_1d
        where  dt =  '${date_var}'
    ) b on a.user_id = b.user_id
    left join (
        select  distinct user_id
        from  ads.ads_wide_user_order_subscrible_ad_1d
        where is_order_user = 1 or is_subscription_user = 1 and dt <= '${date_var}'
    ) c on a.user_id = c.user_id
    group by 1,2

)
,csum as (
    select
     short_play_code
     ,if(reg_days = 0,1,0)  user_type
     ,sum(coins)              coins
     ,sum(bonus)              bonus
    from dwm.dwm_csum_user_episode_unlock_success_1d
    where dt =  '${date_var}'
    group by 1,2
)


insert overwrite table  ads.`ads_bi_short_play_revenue_data_1d` partition(dt='${date_var}')

select
t.*
,s.short_play_name
,s.short_play_name_alias
,array_join(s.language_name,',')  language_name
,s.short_play_type
from (
    select
        COALESCE(t1.short_play_code,t2.short_play_code,t3.short_play_code,'other')    short_play_code
        ,COALESCE(t1.user_type      ,t2.user_type      ,t3.user_type,'other')         user_type
        ,default.bitmap_union(t2.reel_show_unt)                               reel_show_unt
        ,default.bitmap_union(t2.reel_play_unt)                               reel_play_unt

        ,default.bitmap_union(t2.free_reel_play_unt)                          free_reel_play_unt
        ,default.bitmap_union(t2.sub_reel_play_unt)                           sub_reel_play_unt

        ,max(t1.all_income_fix_amt)                                           all_income_fix_amt
        ,max(t1.subscription_amt)                                             subscription_amt
        ,max(t1.order_amt)                                                    order_amt
        ,max(t1.ad_amt_fix)                                                   ad_amt_fix
        ,default.bitmap_union(t1.pay_unt)                                             pay_unt
        ,max(t3.coins)                                                        coins
        ,max(t3.bonus)                                                        bonus

    from      pay_info    t1
    full join short_info  t2 on t1.short_play_code = t2.short_play_code and t1.user_type = t2.user_type
    full join csum        t3 on t1.short_play_code = t3.short_play_code and t1.user_type = t3.user_type
    group by 1,2
) t
left join  dim.dim_short_play_id_info s on t.short_play_code = s.short_play_code