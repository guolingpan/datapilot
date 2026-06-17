/*CREATE TABLE ads.ads_bi_short_play_recharge (
    `dt` date not null comment "日期",
    `short_play_id` int NOT NULL COMMENT "自增的主键id，物理意义上的short_play_id ",
    `language_code` string not NULL COMMENT "语言",
    `country_code` string not NULL COMMENT "国家编码",
    `short_play_code` string NULL COMMENT "短剧编码，长码",
    `amount` double NULL COMMENT "充值金额",
    `id` bigint NOT NULL AUTO_INCREMENT COMMENT "自增id",
    `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP
PRIMARY KEY(dt,`short_play_id`,language_code,country_code)
COMMENT "剧集排名表"
DISTRIBUTED BY HASH(`short_play_id`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"storage_medium" = "SSD"
);*/

insert into ads.ads_bi_short_play_recharge (dt,short_play_id,language_code,country_code,short_play_code,amount,etl_tm)
with pay_info as (
    select
        b.country_code as country_code,
        a.short_play_id  as short_play_id,
        sum(dollar) as all_pay
    from (
             select
                 user_id,
                 pay_amt dollar ,
                 campaign_id,
                 short_play_id
             from dwm.dwm_trade_user_order_1d
             where order_status in (2 ,5)
             union  all
             select
                 user_id,
                 pay_amt as dollar ,
                 campaign_id,
                 short_play_id
             from dwm.dwm_trade_user_subscribe_1d
             where status in (1,2,5)
         ) a
    left join dim.dim_user_account_view b on b.user_id = a.user_id
    where a.short_play_id is not null
    group by
        b.country_code,
        a.short_play_id
)
select '${date_var}' as dt,sp.short_play_id,sp.fst_language_code,pi.country_code,sp.short_play_code,pi.all_pay,now()
from pay_info pi
left join dim.dim_short_play_id_info sp on pi.short_play_id = sp.short_play_id
where sp.short_play_id is not null and sp.fst_language_code is not null and pi.country_code is not null
;