/*
create table test.test_trade_user_order_1d(
    user_id bigint comment "用户id",
    sku_id varchar(65533) comment "充值商品id",
    sku_type int comment "sku类型0.主推SKU 1:B1 2:B2 3:B3 4:B4 5:B5 6 :B6 7:挽留sku",
    order_type int comment "区分充值渠道类型，内购：null值或者1 ；三方支付渠道有这些：3：adyen订单；4：paypal订单，5：stripe",
    platform int comment "手机系统 1:android 2:ios ",
    order_status int comment "1.待支付 2已支付 4 退款（不计入报表） 5退款（计入报表）",
    app_version varchar(255) comment "app版本号",
    app_language varchar(65533) comment "语言",
    campaign_id varchar(255) comment "广告系列id",
    ad_match_id bigint comment "归因id",
    short_play_id bigint comment "充值剧id",
    `short_play_code` bigint COMMENT '充值剧code',
    episode int comment "充值第N集",
    reg_tm string comment "用户注册时间",
    reg_days int comment "活跃时间与注册时间差",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "国家编码",
    reg_platform int comment "平台 1-安卓 2-ios",
    fst_unlock_sp_id bigint comment "首次解锁剧id",
    country_code varchar(255) comment "国家，来源user表",
    sku_name varchar(255) comment "充值商品名称",
    pay_cnt int comment "充值次数",
    pay_amt decimal(20, 6) comment "充值金额($)",
    pay_net_amt decimal(20, 6) comment "净充值金额（扣除通道费）($)",
    fst_tm string comment "首次充值时间",
    lst_tm string comment "末次充值时间",
    etl_tm string comment "清洗时间"
) comment '用户内购充值轻度汇总表'
PARTITIONED BY (`dt` string comment '日期')
row format delimited fields terminated by '\001' lines terminated by '\n'
stored as parquet;

 */
insert overwrite table test.test_trade_user_order_1d
select a.user_id,
       a.sku_id,
       a.sku_type,
       a.order_type,
       a.platform,
       a.order_status,
       a.app_version,
       a.app_language,
       a.campaign_id,
       a.ad_match_id ,
       a.short_play_id,
       cast(a.short_play_code as bigint) short_play_code,
       a.episode,
       b.create_time  as reg_tm,
       datediff(date(a.pay_time),date(b.create_time)) as reg_days,
       b.device_id as reg_device_id,
       b.country_code as reg_country_code,
       b.platform as reg_platform,
       b.short_play_id as fst_unlock_sp_id,
       b.country_code,
       c.product_name as sku_name,
    count(a.user_id) as pay_cnt,
    sum(a.dollar) as pay_amt,
    sum(nvl(a.real_dollar_net,a.dollar*0.85)) as pay_net_amt,
    min(a.pay_time) as fst_tm,
    max(a.pay_time) as lst_tm,
    current_timestamp() as etl_tm,
    date(a.pay_time) as dt
from dwd.dwd_trade_bs_order_view a
    left  join dim.dim_user_account_view b on a.user_id =b.user_id
    left join ods.ods_mg_sku_product c on a.sku_id=c.id
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,28;