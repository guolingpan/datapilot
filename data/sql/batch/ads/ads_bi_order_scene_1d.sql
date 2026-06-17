

/*

CREATE TABLE ads.`ads_bi_order_scene_1d`(
  `md5_key` varchar(65533) NOT NULL COMMENT "",
  `user_type`             string        COMMENT '新老用户',
  `platform`              string        COMMENT '平台',
  `country_code`          string        COMMENT '国家代码',
  `scene`                 string        COMMENT '场景名称',

  `recharge_show_unt`     binary        COMMENT '订单弹窗页面曝光uv',
  `order_create_unt`      binary        COMMENT '订单创建人数',
  `pay_unt`               binary        COMMENT '支付成功人数',
  `order_unt`             binary        COMMENT '内购人数',
  `order_amt`             decimal(20,6) COMMENT '内购金额',
  `subscription_unt`      binary        COMMENT '订阅人数',
  `subscription_amt`      decimal(20,6) COMMENT '订阅金额'
  )
COMMENT '付费运营看板-订单分场景'
PARTITIONED BY (
  `dt` string COMMENT '日期')
stored as orcfile


CREATE TABLE ads.`ads_bi_order_scene_1d` (
  `dt`                date NOT NULL COMMENT "日期(事件时间）",
  `md5_key` varchar(65533) NOT NULL COMMENT "",
  `user_type`         varchar(65533) NOT NULL COMMENT "新老用户",
  `platform`          varchar(65533) NOT NULL COMMENT "平台",
  `country_code`      varchar(65533) NOT NULL COMMENT "国家代码",
  `scene`             varchar(65533) NOT NULL COMMENT "场景名称",

  `recharge_show_unt` bitmap NULL COMMENT "订单弹窗页面曝光uv",
  `order_create_unt`  bitmap NULL COMMENT "订单创建人数",
  `pay_unt`           bitmap NULL COMMENT "支付成功人数",
  `order_unt`         bitmap NULL COMMENT "内购人数",
  `order_amt`         decimal(20, 6) NULL COMMENT "内购金额",
  `subscription_unt`  bitmap NULL COMMENT "订阅人数",
  `subscription_amt`  decimal(20, 6) NULL COMMENT "订阅金额"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `md5_key`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `md5_key`) BUCKETS 3



*/





with recharge_show as (
   select distinct
        a.user_id
        ,if(a.reg_days = 0 ,'新用户','老用户') user_type
        ,a.platform
        ,a.country_code
        ,case when scene = 'ads_coins'                                                     then '解锁弹窗'
              when scene = 'ads_coins,pay_retain_commodity'                                then '解锁弹窗'
              when scene = 'ads_coins,pay_cancel_retention_commodity'                      then '解锁弹窗'
              when scene = 'ads_coins,pay_retain_commodity_sub'                            then '解锁弹窗'
              when scene = 'ads_coins,pay_retain_commodity,pay_cancel_retention_commodity' then '解锁弹窗'

              when scene = 'pay_retain'                                                    then '退出挽留弹窗（内购商品）'
              when scene = 'new_user_iap,new_user_subs'                                    then '新人推荐页'
              when scene = 'subscribe,coin_subscribe'                                      then '订阅详情页'
              when scene = 'activities'                                                    then '常规营销活动'
              when scene = 'custom_activities'                                             then '常规营销活动'
              when scene = 'subscribe'                                                     then '订阅详情页'
              when scene = 'recharge,recharge_subscribe'                                   then 'topup页'
              when scene = 'pay_cancel_retention'                                          then '订单退出挽留弹窗'
              when scene = 'pay_retain_sub'                                                then '退出挽留弹窗（订阅商品）'
              when scene = 'subscribe_expire_popup'                                        then '订阅过期弹窗'
              end as scene_desc
   from  dwm.dwm_trade_user_recharge_show_1d  a
   where dt = '${date_var}'
)
,order_create as (
   select distinct
        user_id
        ,scene
        ,case
              when scene = 'coin_subscribe'                 then '解锁弹窗'
              when scene = 'ads_coins'                      then '解锁弹窗'
              when scene = 'ads_coins,pay_retain_commodity' then '解锁弹窗'
              when scene = 'pay_cancel_retention_commodity' then '解锁弹窗'
              when scene = 'pay_retain_commodity_sub'       then '解锁弹窗'
              when scene = 'pay_retain_commodity'           then '解锁弹窗'
              when scene = 'pay_retain'                     then '退出挽留弹窗（内购商品）'
              when scene = 'new_user_subs'                  then '新人推荐页'
              when scene = 'subscribe'                      then '订阅详情页'
              when scene = 'activities'                     then '常规营销活动'
              when scene = 'custom_activities'              then '常规营销活动'
              when scene = 'new_user_iap'                   then '新人推荐页'
              when scene = 'recharge'                       then 'topup页'
              when scene = 'recharge_subscribe'             then 'topup页'
              when scene = 'pay_cancel_retention'           then '订单退出挽留弹窗'
              when scene = 'pay_retain_sub'                 then '退出挽留弹窗（订阅商品）'
              end as scene_desc
   from  dwm.dwm_trade_wide_order_create_info_1d   a
   where dt = '${date_var}' and  order_create_cnt > 0
)
,pay_success as (
   select distinct
        a.user_id
        ,a.scene
   from dwm.dwm_trade_user_pay_success_1d       a
   where dt = '${date_var}'
)
, pay as (
    select
         a.user_id

        ,max(is_order_user)                  is_order_user
        ,sum(order_amt)                      order_amt

        ,max(is_subscription_user)           is_subscription_user
        ,sum(subscription_amt)               subscription_amt
    from  ads.`ads_wide_user_order_subscrible_ad_1d`   a
    where a.dt = '${date_var}'
    group by  1
)




insert overwrite table  ads.`ads_bi_order_scene_1d` partition(dt = '${date_var}')

select 
md5(concat_ws("-",user_type,platform,country_code,scene))
,*
from  (
  select
      coalesce(t1.user_type,'other')                                        user_type
      ,coalesce(t1.platform,'other')                                        platform
      ,coalesce(t1.country_code,'other')                                    country_code
      ,coalesce(t1.scene_desc,'other')                                      scene
      ,default.bitmap_agg(t1.user_id)                                     recharge_show_unt
      ,default.bitmap_agg(t2.user_id)                                     order_create_unt
      ,default.bitmap_agg(t3.user_id)                                     pay_unt
      ,default.bitmap_agg(if(is_order_user        = 1,t4.user_id,null))   order_unt
      ,sum(t4.order_amt)                                                  order_amt
      ,default.bitmap_agg(if(is_subscription_user = 1,t4.user_id,null))   subscription_unt
      ,sum(t4.subscription_amt)                                           subscription_amt
  from recharge_show       t1
  left join  order_create  t2    on t1.user_id = t2.user_id and t1.scene_desc = t2.scene_desc
  left join  pay_success   t3    on t2.user_id = t3.user_id and t2.scene      = t3.scene
  left join  pay           t4    on t3.user_id = t4.user_id
  group by 1,2,3,4
) t