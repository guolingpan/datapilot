insert overwrite table  ads.`ads_bi_order_activity_1d` partition(dt= '${date_var}')

with show_all as (
    select
         a.app_language
        -- ,a.app_version
        ,a.platform
        ,a.country_code
        ,ifnull(a.activity_id,b.activity_id)  activity_id
        ,ifnull(a.activity_name,b.activity_name)  activity_name
        ,default.bitmap_agg(if(event_name = 'bf_act_entry_show_all', a.user_id,null))  as show_unt
        ,sum(if(event_name = 'bf_act_entry_show_all', show_click_cnt,null))            as show_pv

        ,default.bitmap_agg(if(event_name = 'bf_act_entry_click_all', a.user_id,null)) as click_unt
        ,sum(if(event_name = 'bf_act_entry_click_all', show_click_cnt,null))           as click_pv

    from dwm.dwm_market_user_bf_act_entry_show_click_all_1d   a
    left join dim.dim_mg_resource_recommend_view              b   on a.resource_bit_id = b.id
    where dt =  '${date_var}' and a.event_name in  ('bf_act_entry_show_all','bf_act_entry_click_all')
    group by 1,2,3,4,5
)

, activity_reel_show as (
   select
       b.app_language
    --    ,b.app_version
       ,b.platform
       ,a.country_code
       ,a.activity_id
       ,a.activity_name
       ,default.bitmap_agg(a.user_id) as active_unt
       ,sum(active_cnt)    as active_pv
   from  dwm.dwm_market_user_activity_reel_show_1d a
   left join (
    select distinct
        platform,app_language,app_version,user_id
    from  dwm.dwm_user_wide_active_1d
    where dt = '${date_var}'
   ) b   on  a.user_id = b.user_id
   where dt =  '${date_var}' and a.event_name in  ('activity_reel_show')
   group by 1,2,3,4,5
)
, order_create as (
   select
       a.app_language
    --    ,a.app_version
       ,a.platform
       ,a.country_code
       ,a.activity_id
       ,a.activity_name
       ,default.bitmap_agg(a.user_id) as order_create_unt
   from  dwm.dwm_trade_wide_order_create_info_1d a
   where dt =  '${date_var}' and order_create_cnt > 0
   group by 1,2,3,4,5
)

,order_pay as
(  
select
       a.app_language,
       a.platform,
       a.country_code,
       a.activity_id,
       a.activity_name,
      default.bitmap_agg(a.user_id) as pay_unt,
      sum(pay_amt) as pay_amt,
      default.bitmap_agg(case when  a.type=1 then a.user_id else null end ) as order_unt,
      sum( case when  a.type=1 then  pay_amt else null end ) as order_amt,
      default.bitmap_agg(case when  a.type=2 then a.user_id else null end ) as subscription_unt,
      sum( case when  a.type=2 then  pay_amt else null end ) as subscription_amt
    from  dws.dws_trade_user_first_activity_1d a
   where dt =  '${date_var}'
   group by 1,2,3,4,5
 
)


, result as (
    select

    coalesce(  t1.activity_id,t4.activity_id,t5.activity_id)         as activity_id
    ,coalesce(  t1.activity_name,t4.activity_name,t5.activity_name)  as activity_name
    ,coalesce(  t1.platform,t4.platform,t5.platform)                 as platform
    ,coalesce(  t1.country_code,t4.country_code,t5.country_code)     as country_code
    ,coalesce(  t1.app_language,t4.app_language,t5.app_language)     as app_language
    ,''        as app_version

    ,default.bitmap_union(t1.show_unt)             show_unt
    ,sum(t1.show_pv)                               show_pv
    ,default.bitmap_union(t1.click_unt)            click_unt
    ,sum(t1.click_pv)                              click_pv
    ,default.bitmap_union(t3.active_unt)           activity_unt
    ,sum(t3.active_pv)                             activity_pv

    ,default.bitmap_union(t4.order_create_unt)     order_create_unt

    ,default.bitmap_union(t5.pay_unt)              pay_unt
    ,ifnull(sum(t5.pay_amt),0)                     pay_amt

    ,default.bitmap_union(t5.order_unt)            order_unt
    ,sum(t5.order_amt)                             order_amt

    ,default.bitmap_union(t5.subscription_unt)     subscription_unt
    ,sum(t5.subscription_amt)                      subscription_amt

    from       show_all           t1
    left join  activity_reel_show t3 on t1.app_language = t3.app_language   and t1.platform = t3.platform and t1.country_code = t3.country_code and t1.activity_id = t3.activity_id and t1.activity_name = t3.activity_name
    full join  order_create       t4 on t3.app_language = t4.app_language   and   t3.platform = t4.platform and t3.country_code = t4.country_code and t3.activity_id = t4.activity_id and t3.activity_name = t4.activity_name
    full join  order_pay          t5 on t4.app_language = t5.app_language   and t4.platform = t5.platform and t4.country_code = t5.country_code and t4.activity_id = t5.activity_id and t4.activity_name = t5.activity_name
    group by 1,2,3,4,5,6
)


select
    md5(concat_ws('-',activity_id,activity_name,platform,country_code,app_language,app_version)) md5_key
,CASE
    WHEN country_code IN ('US','GB','DE','FR','CA','IT','AE','IE','AU','BE','PL','DK','NL','QA','KW','LI','LU','MC','NO','PT','SE','CH','ES','SG','NZ','CL')
    THEN 'T1-A'
    WHEN country_code IN ('DZ','OM','AT','BH','PR','CR','RO','PE','SA','MO')
    THEN 'T1-B'
    WHEN country_code IN ('EC','MY','ZA','JP','IL')
    THEN 'T1-C'
    WHEN country_code IN ('CO','MX')
    THEN 'T1-MX'
    WHEN country_code IN ('KP','KR')
    THEN 'T1-KR'
    WHEN country_code IN ('PH','BR','VN','TH','AR','EG','AO','BJ','GQ','TL','TG','DO','CV','HT','GN','GW','GA','KM','LB','LY','RW','MR','MA','MZ','SN','SD','SO','TN','CI','SY','YE','IQ','ID','JO','TD','TW','HK')
    THEN 'T2'
    WHEN country_code IN ('BF','BI','CG','CD','CM','KE','MG','NE','NG','ST','TZ','VE','JM','IR','IN','CF')
    THEN 'T3'
    ELSE 'Other默认'
    END AS country_level
,*
from result r






/*


CREATE TABLE ads.`ads_bi_order_activity_1d`(
  `md5_key`             string COMMENT '',
  `activity_id`         string COMMENT '活动id',
  `activity_name`       string COMMENT '活动名称',
  `platform`            string COMMENT '平台',
  `country_code`        string COMMENT '国家代码',
  `country_level`       string COMMENT '国家分级',

  `app_language`        string COMMENT 'app语言',
  `app_version`         string COMMENT 'app版本',



  `show_unt`            binary COMMENT '资源位曝光人数',
  `show_pv`             bigint COMMENT '资源位曝光次数',
  `click_unt`           binary COMMENT '资源位点击人数',
  `click_pv`            bigint COMMENT '资源位点击次数',
  `activity_unt`        binary COMMENT '活动页面曝光人数',
  `activity_pv`         bigint COMMENT '活动页面曝光次数',

  `order_create_unt`    binary COMMENT '创建订单人数',

  `pay_unt`             binary COMMENT '付费人数',
  `pay_amt`             decimal(20,6) COMMENT '付费收入',

  `order_unt`           binary        COMMENT '内购人数',
  `order_amt`           decimal(20,6) COMMENT '内购收入',
  `subscription_unt`    binary        COMMENT '订阅人数',
  `subscription_amt`    decimal(20,6) COMMENT '订阅收入'


  )
COMMENT '付费运营看板-活动漏斗数据'
PARTITIONED BY (
  `dt` string COMMENT '??')





*/