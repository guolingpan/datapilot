/*
CREATE TABLE dwm.dwm_trade_user_order_1d
(
    stat_date     date           NOT NULL COMMENT '事件分区',
    md5_key       varchar(65533) NOT NULL COMMENT '主键',
    user_id       bigint(20)     NULL COMMENT '用户id',
    sku_id        varchar(65533) NULL COMMENT '充值商品id',
    sku_type      int(11)        NULL COMMENT 'sku类型0.主推SKU 1:B1 2:B2 3:B3 4:B4 5:B5 6 :B6 7:挽留sku',
    order_type    int(11)        NULL COMMENT '区分充值渠道类型，内购：null值或者1 ；三方支付渠道有这些：3：adyen订单；4：paypal订单，5：stripe',
    system_name   int(11)        NULL COMMENT '手机系统 1:android 2:ios ',
    order_status  int(11)        NULL COMMENT '1.待支付 2已支付 4 退款（不计入报表） 5退款（计入报表）',
    app_version   varchar(255)   NULL COMMENT 'app版本号',
    campaign_id   varchar(255)   NULL COMMENT '广告系列id',
    ad_match_id   bigint(20)     NULL COMMENT '归因id',
    short_play_id bigint(20)     NULL COMMENT '充值剧id',
    episode       int(11)        NULL COMMENT '充值第N集',
    reg_tm        datetime       NULL COMMENT '用户注册时间',
    reg_days      int(11)        NULL COMMENT '活跃时间与注册时间差',
    country_code  varchar(255)   NULL COMMENT '国家，来源user表',
    sku_name      varchar(255)   NULL COMMENT '充值商品名称',
    pay_cnt       int(11)        NULL COMMENT '充值次数',
    pay_amt       decimal(20, 6) NULL COMMENT '充值金额($)',
    fst_tm        datetime       NULL COMMENT '首次充值时间',
    lst_tm        datetime       NULL COMMENT '末次充值时间',
    etl_tm        datetime       NULL COMMENT '清洗时间'
) ENGINE = OLAP PRIMARY KEY(stat_date, md5_key)
COMMENT '用户内购充值轻度汇总表'
PARTITION BY RANGE(stat_date)
(start ('2025-04-17') end ('2025-04-23') every (interval 1 day))
DISTRIBUTED BY HASH(md5_key) BUCKETS 1
PROPERTIES (
'bloom_filter_columns' = 'reg_tm, user_id',
'compression' = 'ZSTD',
'dynamic_partition.buckets' = '1',
'dynamic_partition.enable' = 'true',
'dynamic_partition.end' = '3',
'dynamic_partition.history_partition_num' = '0',
'dynamic_partition.prefix' = 'p',
'dynamic_partition.start' = '-2147483648',
'dynamic_partition.time_unit' = 'day',
'dynamic_partition.time_zone' = 'Asia/Shanghai',
'enable_persistent_index' = 'false',
'fast_schema_evolution' = 'true',
'replicated_storage' = 'true',
'replication_num' = '3'
);

 */




insert overwrite dwm.dwm_trade_user_order_1d -- partition(${common_var})  -- range分区写法
select date(a.pay_time) as dt,
       md5(concat_ws('-',date(a.pay_time),a.user_id,a.sku_id,a.sku_type,a.order_type,a.platform,a.order_status,a.app_version,a.app_language,a.campaign_id,a.campaign_id_v5,a.ad_match_id,a.ad_match_id_v5,a.short_play_id,
       a.episode,a.country_code)) as md5_key,
       a.user_id,
       a.sku_id,
       a.sku_type,
       a.order_type,
       a.platform,
       a.order_status,
       a.app_version,
       a.app_language,
       a.campaign_id,
	   a.campaign_id_v5,
       a.ad_match_id ,
	   a.ad_match_id_v5,
       a.short_play_id,
       a.episode,
       b.create_time  as reg_tm,
       datediff(date(a.pay_time),date(b.create_time)) as reg_days,
       b.device_id as reg_device_id,
       b.country_code as reg_country_code,
       b.platform as reg_platform,
       b.short_play_id as fst_unlock_sp_id,
       a.country_code,
       c.product_name as sku_name,
    count(a.user_id) as pay_cnt,
    sum(a.dollar) as pay_amt,
	sum(ifnull(a.real_dollar_net,a.dollar*0.85)) as pay_net_amt, --  2025-05-15增加了净收入字段，历史数据默认按充值数据*0.85来算 
    min(a.pay_time) as fst_tm,
    max(a.pay_time) as lst_tm,
    now() as etl_tm
from dwd.dwd_trade_bs_order_view a
    left  join dim.dim_user_account_view b on a.user_id =b.user_id
    left join ods.ods_mg_sku_product c on a.sku_id=c.id
-- where a.pay_time>=date_sub('${date_var}',interval  30 day) and a.pay_time< date_add('${date_var}',interval 1  day )
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24;














