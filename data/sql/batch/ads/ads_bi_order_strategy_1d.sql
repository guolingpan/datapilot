

/*

    CREATE TABLE ads.`ads_bi_order_strategy_1d`(
      `md5_key`               string NOT NULL       COMMENT '',
      `platform`              string                COMMENT '平台',
      `country_code`          string                COMMENT '国家代码',
      `monetization_id`       string                COMMENT '策略id',
      `strategy_name`         string                COMMENT '策略名称',
      `audience_id`           string                COMMENT '人群包id',
      `audience_name`         string                COMMENT '人群包名称',
      `subscribe_temp_id`     string                COMMENT '订阅模版id',
      `subscribe_temp_name`   string                COMMENT '订阅模版名称',
      `purchase_temp_id`      string                COMMENT '内购模版id',
      `purchase_temp_name`    string                COMMENT '内购模版名称',

      `recharge_show_unt`     binary                COMMENT '策略曝光uv',
      `order_create_unt`      binary                COMMENT '策略创建订单uv',
      `pay_unt`               binary                COMMENT '策略支付成功人数uv',
      `order_unt`             binary                COMMENT '策略内购人数',
      `order_amt`             decimal(20,6)         COMMENT '策略内购金额',
      `subscription_unt`      binary                COMMENT '策略订阅人数',
      `subscription_amt`      decimal(20,6)         COMMENT '策略订阅金额',

      `all_pay_unt`           binary                COMMENT '全策略付费人数',
      `all_pay_amt`           decimal(20,6)         COMMENT '全策略付费金额'
      )
    COMMENT '付费运营看板-订单分策略'
    PARTITIONED BY (
      `dt` string COMMENT '日期')
    stored as orcfile


    CREATE TABLE ads.`ads_bi_order_strategy_1d` (
    `dt`                      date   NOT NULL       COMMENT "日期(事件时间）",
    `md5_key`                 string NOT NULL       COMMENT '',
    `platform`                string                COMMENT '平台',
    `country_code`            string                COMMENT '国家代码',
    `monetization_id`         string                COMMENT '策略id',
    `strategy_name`           string                COMMENT '策略名称',
    `audience_id`             string                COMMENT '人群包id',
    `audience_name`           string                COMMENT '人群包名称',
    `subscribe_temp_id`       string                COMMENT '订阅模版id',
    `subscribe_temp_name`     string                COMMENT '订阅模版名称',
    `purchase_temp_id`        string                COMMENT '内购模版id',
    `purchase_temp_name`      string                COMMENT '内购模版名称',

    `recharge_show_unt`       bitmap                COMMENT '策略曝光uv',
    `order_create_unt`        bitmap                COMMENT '策略创建订单uv',
    `pay_unt`                 bitmap                COMMENT '策略支付成功人数uv',
    `order_unt`               bitmap                COMMENT '策略内购人数',
    `order_amt`               decimal(20,6)         COMMENT '策略内购金额',
    `subscription_unt`        bitmap                COMMENT '策略订阅人数',
    `subscription_amt`        decimal(20,6)         COMMENT '策略订阅金额',

    `all_pay_unt`             bitmap                COMMENT '全策略付费人数',
    `all_pay_amt`             decimal(20,6)         COMMENT '全策略付费金额'

    ) ENGINE=OLAP
    PRIMARY KEY(`dt`, `md5_key`)
    PARTITION BY date_trunc('day', dt)
    DISTRIBUTED BY HASH(`dt`, `md5_key`) BUCKETS 3

*/



insert overwrite   ads.`ads_bi_order_strategy_1d` partition(dt = '${date_var}')


with  audiences as (
    select
     a.user_id
     ,a.monetization_id
     ,b.strategy_name
     ,a.audiences_id audience_id
     ,b.audience_name
     ,b.purchase_temp_id
     ,b.purchase_temp_name
     ,b.subscribe_temp_id
     ,b.subscribe_temp_name
    from  (
        select *
        from  (
            select *,
                    row_number() over(partition by user_id, dt order by event_time DESC) rnk
            from  dwd.dwd_flow_app_audiences_event_view where dt =  '${date_var}'
        ) t where rnk = 1
    ) a
    left join dim.dim_mg_strategy_audience_detail_view  b  on a.monetization_id = b.strategy_id

)



,recharge_show as (
   select
         a.platform
        ,a.country_code
        ,a.is_ads_coins_scene_user
        ,b.*
   from  (
        select distinct user_id,platform,country_code,max(if(scene = 'ads_coins',1,0)) over(partition by user_id) is_ads_coins_scene_user
        from dwm.dwm_trade_user_recharge_show_1d
        where dt = '${date_var}'
   )  a
   join audiences b  on a.user_id = b.user_id
)
,order_create as (
   select distinct  a.user_id
   from  dwm.dwm_trade_wide_order_create_info_1d   a
   where dt = '${date_var}'  and order_create_cnt > 0  --and scene = 'ads_coins'
)
,pay_success as (
   select distinct  a.user_id
   from dwm.dwm_trade_user_pay_success_1d       a
   where dt = '${date_var}' --and scene = 'ads_coins'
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



, result as (


    select
        ifnull(t1.platform                  ,'other')                               platform
        ,ifnull(t1.country_code             ,'other')                               country_code
        ,ifnull(t1.monetization_id          ,'other')                               monetization_id
        ,ifnull(t1.strategy_name            ,'other')                               strategy_name
        ,ifnull(t1.audience_id              ,'other')                               audience_id
        ,ifnull(t1.audience_name            ,'other')                               audience_name
        ,ifnull(t1.subscribe_temp_id        ,'other')                               subscribe_temp_id
        ,ifnull(t1.subscribe_temp_name      ,'other')                               subscribe_temp_name
        ,ifnull(t1.purchase_temp_id         ,'other')                               purchase_temp_id
        ,ifnull(t1.purchase_temp_name       ,'other')                               purchase_temp_name



        ,default.bitmap_agg(t1.user_id)                                             recharge_show_unt
        ,default.bitmap_agg(t2.user_id)                                             order_create_unt
        ,default.bitmap_agg(t3.user_id)                                             pay_unt

        ,default.bitmap_agg(if(t4.is_order_user        = 1,t4.user_id,null))        order_unt
        ,sum(t4.order_amt)                                                          order_amt
        ,default.bitmap_agg(if(t4.is_subscription_user = 1,t4.user_id,null))        subscription_unt
        ,sum(t4.subscription_amt)                                                   subscription_amt

        ,default.bitmap_agg(if(t5.is_order_user = 1 or t5.is_subscription_user = 1,t5.user_id,null))     all_pay_unt
        ,ifnull(sum(t5.order_amt),0) + ifnull(sum(t5.subscription_amt),0)                                all_pay_amt
    from recharge_show       t1
    left join  order_create  t2    on t1.user_id = t2.user_id  and t1.is_ads_coins_scene_user = 1
    left join  pay_success   t3    on t2.user_id = t3.user_id
    left join  pay           t4    on t3.user_id = t4.user_id
    left join  pay           t5    on t1.user_id = t5.user_id
     group by 1,2,3,4,5,6,7,8,9,10
)
select
md5(concat_ws('-'
,platform,country_code,monetization_id,strategy_name,audience_id,audience_name,subscribe_temp_id,subscribe_temp_name,purchase_temp_id,purchase_temp_name))
,*
from  result r