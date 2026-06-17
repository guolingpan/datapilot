/*

CREATE TABLE ads.`ads_bi_h5_short_play_data_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `md5_key` varchar(65533) NOT NULL COMMENT "",
  `app_language` varchar(65533) NOT NULL COMMENT "app语言",
  `country_code` varchar(65533) NOT NULL COMMENT "国家编码",
  `resource_bit_id` varchar(65533) NOT NULL COMMENT "资源位id",
  `h5_address` varchar(65533) NOT NULL COMMENT "H5链接地址",
  `short_play_code` varchar(65533) NOT NULL COMMENT "短剧Code",
  `short_play_name` varchar(65533) NULL COMMENT "短剧名称",
  `short_play_name_alias` varchar(65533) NULL COMMENT "短剧名称（别名）",
  `show_pv` bigint(20) NULL COMMENT "H5页面曝光pv",
  `show_uv` bitmap NULL COMMENT "H5页面曝光UV",
  `click_pv` bigint(20) NULL COMMENT "H5页面点击pv",
  `click_uv` bitmap NULL COMMENT "H5页面点击UV",
  `reel_play_unt` bitmap NULL COMMENT "播放人数",
  `watch_times` bigint(20) NULL COMMENT "播放时长(秒)",
  `short_cnt` bigint(20) NULL COMMENT "播放部数",
  `episode_cnt` bigint(20) NULL COMMENT "播放集数",
  `pay_unt` bitmap NULL COMMENT "付费人数",
  `all_income` decimal(20, 6) NULL COMMENT "总收入",
  `subscription_unt` bitmap NULL COMMENT "订阅人数",
  `subscription_amt` decimal(20, 6) NULL COMMENT "订阅收入",
  `order_unt` bitmap NULL COMMENT "内购人数",
  `order_amt` decimal(20, 6) NULL COMMENT "内购收入",
  `ad_unt` bitmap NULL COMMENT "广告人数",
  `ad_amt_fix` decimal(20, 6) NULL COMMENT "广告收入"
) ENGINE=OLAP 
PRIMARY KEY(`dt`, `md5_key`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `md5_key`) BUCKETS 3 


*/



insert overwrite table ads.ads_bi_h5_short_play_data_1d partition(dt= '${date_var}')

with resource as(
    select
        a.user_id
        ,a.app_language
        ,a.country_code
        ,a.resource_bit_id
        ,c.skip_value          h5_address
        ,c.h5_link_id
        ,a.short_play_code
        ,b.short_play_name
        ,b.short_play_name_alias
        ,sum(if(event_name =  'bf_act_entry_show_all',1,0))           show_pv
        ,sum(if(event_name =  'bf_act_entry_click_all',1,0))          click_pv
    from dwm.`dwm_market_user_bf_act_entry_show_click_all_1d`  a
    left join dim.dim_short_play_id_info                       b on a.short_play_code = b.short_play_code
    left join (
        select
            id,
            skip_value,
            regexp_extract(skip_value, ".*h5Link\/FULL\/(\\d+)\/.*", 1) h5_link_id
        from  dim.dim_mg_resource_recommend_view
        where  skip_type = 1 and skip_value like '%h5Link%'
    )                                                          c on a.resource_bit_id = c.id
    where dt =  '${date_var}'
    group by 1,2,3,4,5,6,7,8,9
)
,reel_play as (
    select
        user_id
        ,h5_link_id
        ,count(distinct short_play_code)  short_cnt
        ,count(distinct concat('-',short_play_code,episode) ) episode_cnt
    from  `dwm`.`dwm_watch_user_reel_play_1d`
    where dt =  '${date_var}'
    group by 1,2
)
,play_time_real as (
    select
        user_id
        ,h5_link_id
        ,sum(watch_times)  watch_times
    from  dwm.dwm_watch_user_play_time_real_1d
    where dt =  '${date_var}'
    group by 1,2
)
,pay_info as (
    select
        user_id
        ,sum(subscription_amt)      subscription_amt
        ,sum(order_amt)             order_amt
        ,sum(ad_amt_fix)            ad_amt_fix
        ,max(is_order_user)         is_order_user
        ,max(is_subscription_user)  is_subscription_user
        ,max(is_ad_user)            is_ad_user
    from  ads.ads_wide_user_order_subscrible_ad_1d
    where dt =  '${date_var}'
    group by 1
)




select 
    md5(concat_ws('-',app_language,country_code,resource_bit_id,h5_address,short_play_code,short_play_name,short_play_name_alias)) md5_key
    ,*
from  (

select
coalesce(t1.app_language,'other')  app_language
,coalesce(t1.country_code,'other') country_code
,coalesce(t1.resource_bit_id,'other') resource_bit_id
,coalesce(t1.h5_address,'other')        h5_address
,coalesce(t1.short_play_code,'other')        short_play_code
,coalesce(t1.short_play_name,'other')          short_play_name
,coalesce(t1.short_play_name_alias,'other')     short_play_name_alias

,sum(t1.show_pv)                                                                                show_pv
,default.bitmap_agg(if(t1.show_pv  > 0,t1.user_id,null))                                           show_uv

,sum(t1.click_pv)                                                                               click_pv
,default.bitmap_agg(if(t1.click_pv > 0,t1.user_id,null))                                           click_uv

,default.bitmap_agg(t2.user_id)                                                                 reel_play_unt
,sum(t3.watch_times)                                                                            watch_times
,sum(t2.short_cnt)                                                                              short_cnt
,sum(t2.episode_cnt)                                                                            episode_cnt

,default.bitmap_agg(if(t4.is_order_user = 1 || t4.is_subscription_user = 1,t4.user_id,null))    pay_unt
,COALESCE(sum(subscription_amt),0) + COALESCE(sum(order_amt),0) + COALESCE(sum(ad_amt_fix),0)   all_income

,default.bitmap_agg(if(t4.is_subscription_user = 1,t4.user_id,null))                            subscription_unt
,sum(t4.subscription_amt)                                                                       subscription_amt

,default.bitmap_agg(if(t4.is_order_user        = 1,t4.user_id,null))                            order_unt
,sum(t4.order_amt)                                                                              order_amt

,default.bitmap_agg(if(t4.is_ad_user           = 1,t4.user_id,null))                            ad_unt
,sum(t4.ad_amt_fix)                                                                             ad_amt_fix

from resource               t1
left join reel_play         t2 on t1.user_id = t2.user_id and t1.h5_link_id = t2.h5_link_id
left join play_time_real    t3 on t1.user_id = t3.user_id and t1.h5_link_id = t3.h5_link_id
left join pay_info          t4 on t1.user_id = t4.user_id
group by 1,2,3,4,5,6,7
) t

