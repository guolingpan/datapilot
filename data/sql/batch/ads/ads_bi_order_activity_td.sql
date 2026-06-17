insert overwrite table  ads.`ads_bi_order_activity_td` partition(dt= '${date_var}')


select
    md5(concat_ws('-',
        `activity_id`
        ,`activity_name`
        ,`platform`
        ,`country_code`
        ,`country_level`
        ,`app_language`
        ,`app_version`
    ))  md5_key
    ,`activity_id`
    ,`activity_name`
    ,`platform`
    ,`country_code`
    ,`country_level`
    ,`app_language`
    ,`app_version`

,default.bitmap_union(show_unt)          show_unt
,sum(show_pv)                            show_pv
,default.bitmap_union(click_unt)         click_unt
,sum(click_pv)                           click_pv
,default.bitmap_union(activity_unt)      activity_unt
,sum(activity_pv)                        activity_pv

,default.bitmap_union(order_create_unt)  order_create_unt

,default.bitmap_union(pay_unt)           pay_unt
,sum(pay_amt)                            pay_amt

,default.bitmap_union(order_unt)         order_unt
,sum(order_amt)                          order_amt

,default.bitmap_union(subscription_unt)  subscription_unt
,sum(subscription_amt)                   subscription_amt


from ads.`ads_bi_order_activity_1d`
where dt >= '2025-08-01' and  dt<= '${date_var}'

group by 1,2,3,4,5,6,7,8



/*


CREATE TABLE ads.`ads_bi_order_activity_td`(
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