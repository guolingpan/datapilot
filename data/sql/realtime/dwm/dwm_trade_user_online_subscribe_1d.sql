/**
CREATE TABLE dwm.dwm_trade_user_online_subscribe_1d
(
    dt                 date comment '日期(事件时间）',
    user_id            bigint(20) comment '用户id',
    md5_key            string comment 'md5_key',
    product_id         int comment '充值类型id',
    platform           string comment '手机系统（来源 platform 1：android 2：ios) ',
    country_code       string comment '国家编码',
    source             string comment '订阅场景',
    app_version        varchar(50) comment 'app版本号（来源client_version）',
    campaign_id        varchar(255) comment '广告系列id',
    ad_match_id        bigint(20) comment '归因id',
    short_play_id      bigint(20) comment '充值剧id',
    short_play_code    bigint(20) comment '充值剧code',
    episode            bigint(20) comment '在第n集的充值',
    reg_tm             datetime comment '注册日期（年月日-时分秒)',
    reg_days           int comment '在期留存天数（针对注册的日期）可以用来判断是否是新老用户',
    reg_device_id        varchar(65533) comment '设备id',
    reg_country_code     varchar(65533) comment '国家编码',
    reg_platform         int comment '平台 1-安卓 2-ios',
    fst_unlock_sp_id bigint comment '首次解锁剧id',
    fst_tm             datetime comment '首次订阅时间',
    lst_tm             datetime comment '末次订阅时间',
    etl_tm             datetime comment '清洗时间'
) ENGINE = olap PRIMARY KEY(dt,user_id,md5_key)
comment '交易域--在期会员表'
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(user_id)  BUCKETS 1
PROPERTIES (
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false",
"compression" = "ZSTD",
"storage_medium" = "SSD"
);

 */
insert overwrite dwm.dwm_trade_user_online_subscribe_1d
with se as(
    select date(min(start_time)) as start_dt,date(max(end_time)) as end_dt
    from dwd.dwd_trade_subscription_user_view
    where status=1
), dt_range as(
    select date(date_add(start_dt,interval rn-1 day)) as dt
    from(
    select start_dt,row_number() over() as rn
    from(
        select start_dt,split(repeat(',',datediff(end_dt,start_dt)),',') as arr from se
        )t1,unnest(arr) as unnest
    )t2
)
select dt_range.dt,a.user_id,
       md5(concat_ws('_',a.product_id,a.platform,a.country_code,a.source,a.app_version,a.campaign_id,a.ad_match_id,a.short_play_id,
       a.short_play_code,a.episode)) as md5_key,
       a.product_id,a.platform,a.country_code,a.source,a.app_version,a.campaign_id,a.ad_match_id,a.short_play_id,
       a.short_play_code,a.episode,
       b.create_time as reg_tm,datediff(dt_range.dt,b.create_time) as reg_days,b.device_id as reg_device_id,b.country_code as reg_country_code,
       b.platform as reg_platform,b.short_play_id as fst_unlock_sp_id,
       min(a.create_time) as fst_tm,
       max(a.create_time) as lst_tm,
       now() as etl_tm
from dt_range
left join dwd.dwd_trade_subscription_user_view a on a.status=1 and date(a.start_time)<=dt_range.dt and date(a.end_time)>=dt_range.dt
left join dim.dim_user_account_view b on a.user_id=b.user_id
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19;