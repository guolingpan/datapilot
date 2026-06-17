insert overwrite ads.`ads_bi_short_play_popularity_1h`  partition(dt='${date_var}')



with short_play as (
   select
        a.dt
        ,hour(a.server_time)  hours
        ,get_json_object(a.event_extra,'$.reel_id') short_play_code
        ,a.country_code
        ,a.app_language
        ,if(datediff(a.dt,b.dt) <=7,'新','老') user_type
        ,a.platform
        -- ,bitmap_agg(if(event_name='reel_show', a.user_id,null))                                                                   reel_show_unt
        -- ,count(DISTINCT if(event_name='reel_show', a.event_id,null))                                                              reel_show_cnt

        ,bitmap_empty()                                                                                                              reel_show_unt
        ,0                                                                                                                           reel_show_cnt

        ,count(DISTINCT if(event_name='ad_real_impressions', a.event_id,null))                                                       ad_real_impressions_cnt
        ,bitmap_agg(if(event_name='like_click', a.user_id,null))                                                                     like_click_unt
        ,bitmap_agg(if(event_name='play_time_real' and get_json_object(a.event_extra,'$.seconds') >=5 , a.user_id,null))             eff_play_unt
   from  dwd.dwd_flow_app_event_all_view  a
   left join  dim.dim_user_account_view   b  on a.user_id = b.user_id
   where a.dt =  '${date_var}' and event_name  in  (
    -- 'reel_show',
    'ad_real_impressions','like_click','play_time_real')
   group by 1,2,3,4,5,6,7
)




, reel_play_mid as (
   select
         hour(a.server_time)  hours
        ,get_json_object(a.event_extra,'$.reel_id') short_play_code
        ,a.country_code
        ,a.app_language
        ,if(datediff(a.dt,b.dt) <=7,'新','老') user_type
        ,a.platform
        ,bitmap_agg(a.user_id)                                                                                                         reel_play_unt
        ,count(DISTINCT event_id)                                                                                                      reel_play_cnt
        ,bitmap_agg(if(get_json_object(a.event_extra,'$.episode')  = c.total_episodes,a.user_id,null))                                 finish_reel_play_unt

        ,bitmap_agg(if(get_json_object(a.event_extra,'$.lock_begin')  = get_json_object(a.event_extra,'$.episode'),a.user_id,null))                                       lock_unt
   from  dwd.dwd_flow_app_event_all_view  a
   left join dim.dim_user_account_view    b on a.user_id = b.user_id
   left join dim.dim_short_play_id_info   c on get_json_object(a.event_extra,'$.reel_id') = c.short_play_code
   where a.dt =  '${date_var}' and event_name  =  'reel_play'
   group by 1,2,3,4,5,6
)


, reel_play as (
   select
    a.hours
   ,a.short_play_code
   ,a.country_code
   ,a.app_language
   ,a.user_type
   ,a.platform
   ,max(a.reel_play_cnt)                              reel_play_cnt
   ,bitmap_union(a.reel_play_unt)                     reel_play_unt
   ,bitmap_union(b.reel_play_unt)                     reel_play_total_unt
   ,bitmap_union(a.finish_reel_play_unt)              finish_reel_play_unt
   ,bitmap_union(b.finish_reel_play_unt)              finish_reel_play_total_unt

   ,bitmap_union(a.lock_unt)                          lock_unt
   from       reel_play_mid a
   left join  reel_play_mid b  on a.hours >= b.hours and a.short_play_code = b.short_play_code and a.country_code = b.country_code and a.app_language = b.app_language and a.user_type =b.user_type and a.platform = b.platform
   group by 1,2,3,4,5,6
)

,unlock as (
   select
        a.dt
        ,hour(a.server_time)  hours
        ,get_json_object(a.event_extra,'$.reel_id') short_play_code
        ,a.country_code
        ,a.app_language
        ,if(datediff(a.dt,b.dt) <=7,'新','老') user_type
        ,a.platform
        ,bitmap_agg(if(cast(get_json_object(a.event_extra,'$.episode') as int) = cast(get_json_object(a.event_extra,'$.lock_begin') as int) + 1, a.user_id,null))      unlock_unt
   from  dwd.dwd_flow_app_event_all_view  a
   left join  dim.dim_user_account_view   b  on a.user_id = b.user_id
   where a.dt =  '${date_var}' and event_name  in  ('episode_unlock_success', 'episode_unlock_ad_success', 'episode_unlock_free_success')
   group by 1,2,3,4,5,6,7
)

,pay_s       as (

        select  dt,app_language,country_code,order_no
        from  dwm.dwm_trade_user_pay_success_1d where dt <= date_add('${date_var}',2)
        qualify row_number() over(partition by order_no order by lst_tm desc,order_no,country_code,app_language) = 1
)
,order_tb    as (
    select
         a.dt
        ,hour(a.create_time)  hours
        ,a.short_play_code
        ,b.country_code
        ,b.app_language
        ,if(datediff(a.dt,c.dt) <=7,'新','老') user_type
        ,a.platform
        ,bitmap_agg(a.user_id)              as order_unt
        ,sum(dollar)                        as order_amt
    from dwd.dwd_trade_bs_order_view     a
    left join pay_s                      b  on  replace(a.order_no,'-refund','')  = b.order_no
    left join dim.dim_user_account_view  c  on a.user_id = c.user_id
    where a.dt = '${date_var}' and a.order_status in (2,5)
    group by  1,2,3,4,5,6,7
)

, subscription as (
    select
         a.dt
        ,hour(a.create_time)  hours
        ,a.short_play_code
        ,b.country_code
        ,b.app_language
        ,if(datediff(a.dt,c.dt) <=7,'新','老') user_type
        ,a.platform
        ,bitmap_agg(a.user_id)         as subscription_unt
        ,sum(real_dollar)              as subscription_amt

        ,bitmap_agg(if(first_subscription <> 1,a.user_id,null))         as resubscription_unt
        ,sum(if(first_subscription <> 1,a.real_dollar,null))            as resubscription_amt

        ,bitmap_agg(if(first_subscription =  1,a.user_id,null))         as first_subscription_unt
        ,sum(if(first_subscription = 1,a.real_dollar,null))             as first_subscription_amt
    from  dwd.dwd_trade_subscription_user_view a
    left join pay_s                      b  on  replace(a.order_no,'-refund','')  = b.order_no
    left join dim.dim_user_account_view  c  on a.user_id = c.user_id
    where a.dt = '${date_var}' and a.status in (1,2,5)
    group by  1,2,3,4,5,6,7
)
, ad as (
    select
         a.dt
        ,hour(a.server_time)  hours
        ,get_json_object(a.event_extra,'$.reel_id')  short_play_code
        ,a.country_code
        ,a.app_language
        ,if(datediff(a.dt,b.dt) <=7,'新','老') user_type
        ,a.platform
        ,bitmap_agg(a.user_id)         as ad_unt
        ,sum(ifnull(c.rate,1) * get_json_object(a.event_extra,'$.ecpm'))  as ad_amt
    from  dwd.dwd_flow_app_event_all_view    a
    left join dim.dim_user_account_view  b  on a.user_id = b.user_id
    left join dim.dim_admob_amt_fix_rate_info  c on a.dt = c.dt and a.country_code = c.country_code and get_json_object(a.event_extra,'$.ad_unit_id') = c.ad_unit
    where a.dt = '${date_var}' and event_name = 'ad_revenue'
    group by  1,2,3,4,5,6,7
)




, temp as (

select
 COALESCE(t1.hours          ,t2.hours          ,t3.hours          ,t5.hours          ,t6.hours          ,t7.hours          ,t8.hours          )           hours
,COALESCE(t1.short_play_code,t2.short_play_code,t3.short_play_code,t5.short_play_code,t6.short_play_code,t7.short_play_code,t8.short_play_code)           short_play_code
,COALESCE(t1.country_code   ,t2.country_code   ,t3.country_code   ,t5.country_code   ,t6.country_code   ,t7.country_code   ,t8.country_code   )           country_code
,COALESCE(t1.app_language   ,t2.app_language   ,t3.app_language   ,t5.app_language   ,t6.app_language   ,t7.app_language   ,t8.app_language   )           app_language
,COALESCE(t1.user_type      ,t2.user_type      ,t3.user_type      ,t5.user_type      ,t6.user_type      ,t7.user_type      ,t8.user_type      )           user_type
,COALESCE(t1.platform       ,t2.platform       ,t3.platform       ,t5.platform       ,t6.platform       ,t7.platform       ,t8.platform       )           platform
,max(t1.spend)                               spend
,max(t1.clicks)                              clicks
,max(t1.impressions)                         impressions
,bitmap_union(t2.reel_show_unt)              reel_show_unt
,max(t2.reel_show_cnt)                       reel_show_cnt
,bitmap_union(t3.reel_play_unt)              reel_play_unt
,max(t3.reel_play_cnt)                       reel_play_cnt

,bitmap_union(t1.reel_play_total_unt)        reel_play_total_unt
,bitmap_union(t3.finish_reel_play_unt)       finish_reel_play_unt
,bitmap_union(t1.finish_reel_play_total_unt) finish_reel_play_total_unt

,max(t2.ad_real_impressions_cnt)             ad_real_impressions_cnt
,bitmap_union(t2.like_click_unt)             like_click_unt
,bitmap_union(t2.eff_play_unt)               eff_play_unt
,bitmap_union(t3.lock_unt)                   lock_unt
,bitmap_union(t5.unlock_unt)                 unlock_unt


,bitmap_union(bitmap_or(ifnull(t6.order_unt,bitmap_empty()),ifnull(t7.subscription_unt,bitmap_empty())))  pay_unt

,bitmap_union(t6.order_unt)                  order_unt
,bitmap_union(t7.subscription_unt)           subscription_unt
,bitmap_union(t7.resubscription_unt)         resubscription_unt
,bitmap_union(t7.first_subscription_unt)     first_subscription_unt
,ifnull(max(t6.order_amt),0) + ifnull(max(t7.subscription_amt),0) + ifnull(max(t8.ad_amt),0)     all_income
,ifnull(max(t6.order_amt),0)                 order_amt
,ifnull(max(t7.subscription_amt),0)          subscription_amt
,ifnull(max(t7.resubscription_amt),0)        resubscription_amt
,ifnull(max(t7.first_subscription_amt),0)    first_subscription_amt
,ifnull(max(t8.ad_amt),0)                    ad_amt



from (
    select  *
    from  ads.`ads_bi_short_play_popularity_1h_mid`
    where dt =  '${date_var}'
)                       t1
full join  short_play   t2 on t1.hours = t2.hours and t1.short_play_code = t2.short_play_code and t1.country_code = t2.country_code and t1.app_language = t2.app_language and t1.user_type = t2.user_type and t1.platform = t2.platform
full join  reel_play    t3 on t1.hours = t3.hours and t1.short_play_code = t3.short_play_code and t1.country_code = t3.country_code and t1.app_language = t3.app_language and t1.user_type = t3.user_type and t1.platform = t3.platform
full join  unlock       t5 on t1.hours = t5.hours and t1.short_play_code = t5.short_play_code and t1.country_code = t5.country_code and t1.app_language = t5.app_language and t1.user_type = t5.user_type and t1.platform = t5.platform
full join  order_tb     t6 on t1.hours = t6.hours and t1.short_play_code = t6.short_play_code and t1.country_code = t6.country_code and t1.app_language = t6.app_language and t1.user_type = t6.user_type and t1.platform = t6.platform
full join  subscription t7 on t1.hours = t7.hours and t1.short_play_code = t7.short_play_code and t1.country_code = t7.country_code and t1.app_language = t7.app_language and t1.user_type = t7.user_type and t1.platform = t7.platform
full join  ad           t8 on t1.hours = t8.hours and t1.short_play_code = t8.short_play_code and t1.country_code = t8.country_code and t1.app_language = t8.app_language and t1.user_type = t8.user_type and t1.platform = t8.platform
group by 1,2,3,4,5,6

)


select
'${date_var}'  dt
,md5(concat_ws('-',hours,a.short_play_code,country_code,app_language,user_type,platform)) md5_key
,a.*
,TIMESTAMPDIFF(HOUR, b.origin_release_time,'${date_var}' ) online_hours
,b.short_play_name
,b.short_play_name_alias
,array_join(b.language_name,',')
,''  language_name_cn
,b.short_play_type_name
from temp                               a
left join  dim.dim_short_play_id_info   b  on a.short_play_code = b.short_play_code





/*

CREATE TABLE ads.`ads_bi_short_play_popularity_1h_new` (
  `dt`                         date            NOT NULL COMMENT "日期(事件时间）",
  `md5_key`                    varchar(65533)  NOT NULL COMMENT "md5_key",
  `hours`                      int(11)             NULL COMMENT "小时",
  `short_play_code`            int(11)             NULL COMMENT "短剧CODE",
  `country_code`               varchar(65533)      NULL COMMENT "国家代码",
  `app_language`               varchar(65533)      NULL COMMENT "APP_语言",
  `user_type`                  varchar(65533)      NULL COMMENT "新老客",
  `platform`                   varchar(65533)      NULL COMMENT "平台",
  `spend`                      decimal(20,6)       NULL COMMENT "消耗",
  `clicks`                     int(11)             NULL COMMENT "点击量",
  `impressions`                int(11)             NULL COMMENT "广告曝光",
  `reel_show_unt`              bitmap              NULL COMMENT "曝光人数",
  `reel_show_cnt`              int(11)             NULL COMMENT "曝光次数",
  `reel_play_unt`              bitmap              NULL COMMENT "播放人数",
  `reel_play_cnt`              int(11)             NULL COMMENT "播放次数",
  `reel_play_total_unt`        bitmap              NULL COMMENT "累计播放人数",
  `finish_reel_play_unt`       bitmap              NULL COMMENT "完播人数",
  `finish_reel_play_total_unt` bitmap              NULL COMMENT "累计完播人数",
  `ad_real_impressions_cnt`    int(11)             NULL COMMENT "广告场景次数",
  `like_click_unt`             bitmap              NULL COMMENT "点赞人数",
  `eff_play_unt`               bitmap              NULL COMMENT "有效播放人数",
  `lock_unt`                   bitmap              NULL COMMENT "卡点人数",
  `unlock_unt`                 bitmap              NULL COMMENT "卡点解锁人数",
  `pay_unt`                    bitmap              NULL COMMENT "付费人数",
  `order_unt`                  bitmap              NULL COMMENT "内购人数",
  `subscription_unt`           bitmap              NULL COMMENT "订阅人数",
  `resubscription_unt`         bitmap              NULL COMMENT "订阅续订人数",
  `first_subscription_unt`     bitmap              NULL COMMENT "订阅首订人数",
  `all_income`                 decimal(20,6)       NULL COMMENT "总付费金额",
  `order_amt`                  decimal(20,6)       NULL COMMENT "内购金额",
  `subscription_amt`           decimal(20,6)       NULL COMMENT "订阅金额",
  `resubscription_amt`         decimal(20,6)       NULL COMMENT "订阅续订金额",
  `first_subscription_amt`     decimal(20,6)       NULL COMMENT "订阅首订金额",
  `ad_amt`                     decimal(20,6)       NULL COMMENT "广告金额",
  `online_hours`               int(11)             NULL COMMENT "上线多少小时",
  `short_play_name`            varchar(65533)      NULL COMMENT "短剧名称",
  `short_play_name_alias`      varchar(65533)      NULL COMMENT "剧别名",
  `language_name`              varchar(65533)      NULL COMMENT "剧语言",
  `language_name_cn`           varchar(65533)      NULL COMMENT "剧语言(中文)",
  `short_play_type_name`       varchar(65533)      NULL COMMENT "剧类型"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `md5_key`)
COMMENT "小时级别消耗表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `md5_key`) BUCKETS 5

*/