/**
create table dwm.dwm_trade_user_subscribe_1d(
    dt string comment "日期(事件时间）",
    user_id bigint comment "用户id",
    product_id int comment "充值类型id",
    platform varchar(65533) comment "手机系统（来源 platform 1：android 2：ios) ",
    country_code varchar(65533) comment "国家编码",
    source varchar(65533) comment "订阅场景",
    status int comment "订阅状态 0 未确认 1 正常 2 已退款 3 续费失败4退款，5退款",
    first_subscription int comment "是否首次订阅",
    app_version varchar(50) comment "app版本号（来源client_version）",
    app_language varchar(65533) comment "语言",
    campaign_id varchar(255) comment "广告系列id",
    ad_match_id bigint comment "归因id",
    short_play_id bigint comment "充值剧id",
    short_play_id bigint comment "充值剧code",
    episode bigint comment "在第n集的充值",
    duration bigint comment "订阅时长(天)",
    reg_tm string comment "注册日期（年月日-时分秒)",
    reg_days int comment "付费留存天数（针对注册的日期）可以用来判断是否是新老用户",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "国家编码",
    reg_platform int comment "平台 1-安卓 2-ios",
    fst_unlock_sp_id bigint comment "首次解锁剧id",
    pay_cnt bigint comment "充值次数",
    pay_amt decimal(20, 6) comment "充值金额-美金（来源real_dollar）",
    pay_net_amt decimal(20, 6) comment "扣通道费后订阅金额",
    fst_tm string comment "当天首次订阅时间",
    lst_tm string comment "当天末次订阅时间",
    etl_tm string comment "清洗时间"
) comment '订阅-用户订阅1日轻度汇总表'
row format delimited fields terminated by '\001' lines terminated by '\n'
stored as parquet;

 */


insert overwrite table dwm.dwm_trade_user_subscribe_1d
select date(a.create_time) as dt,a.user_id,a.product_id,a.platform,a.country_code,a.source,a.status,
       a.first_subscription,a.app_version,a.app_language,a.campaign_id,a.ad_match_id
       ,a.short_play_id
       ,cast(a.short_play_code as bigint) short_play_code
       ,a.episode,
       nvl(b.duration,-99) as duration,c.create_time as reg_tm,datediff(a.create_time,c.create_time) as reg_days,
       c.device_id as reg_device_id,
       c.country_code as reg_country_code,
       c.platform as reg_platform,
       c.short_play_id as fst_unlock_sp_id,
       count(order_no) as subscribe_cnt,
       sum(real_dollar) as subscribe_amt,
       sum(real_dollar_net) as  subscribe_net_amt,
       min(pay_time) as fst_tm,
       max(pay_time) as lst_tm,
       current_timestamp() as elt_tm
from dwd.dwd_trade_subscription_user_view a
left join dim.dim_sub_product_info_view b
    on a.product_id=b.product_id
left join dim.dim_user_account_view c on a.user_id=c.user_id
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22