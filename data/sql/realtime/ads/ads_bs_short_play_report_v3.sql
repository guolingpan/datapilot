

--  CREATE TABLE `hi_short_play_report_v3` (
--   `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
--   `dt` date NOT NULL COMMENT '日期',
--   `short_play_id` bigint DEFAULT NULL COMMENT '短剧Id',
--   `iap_income_match` decimal(20,10) DEFAULT NULL COMMENT '端内IAP收入（归因到该剧的用户在该端内的所有收入）',
--   `iap_income_natural` decimal(20,10) DEFAULT NULL COMMENT '端内IAP收入（自然用户在该剧中的收入）',
--   `iap_income_other` decimal(20,10) DEFAULT NULL COMMENT '端内IAP收入(归因到其它剧的用户在该剧中的收入)',
--   `iaa_income_match` decimal(20,10) DEFAULT NULL COMMENT '端内IAA收入（归因到该剧的用户在该端内的所有收入）',
--   `iaa_income_natural` decimal(20,10) DEFAULT NULL COMMENT '端内IAA收入(自然用户在该剧中的收入）',
--   `iaa_income_other` decimal(20,10) DEFAULT NULL COMMENT '端内IAA收入 (归因到其它剧的用户在该剧中的收入)',
--   `subscription_income_match` decimal(20,10) DEFAULT NULL COMMENT '端内订阅收入（归因到该剧的用户在该端内的所有收入）',
--   `subscription_income_natural` decimal(20,10) DEFAULT NULL COMMENT '端内订阅收入（自然用户在该剧中的收入）',
--   `subscription_income_other` decimal(20,10) DEFAULT NULL COMMENT '端内订阅收入(归因到其它剧的用户在该剧中的收入)',
--   `h5_income_match` decimal(20,10) DEFAULT NULL COMMENT 'H5支付收入（归因到该剧的用户在该端内的所有收入）',
--   `h5_income_natural` decimal(20,10) DEFAULT NULL COMMENT 'H5支付收入（自然用户在该剧中的收入）',
--   `h5_income_other` decimal(20,10) DEFAULT NULL COMMENT 'H5支付收入 (归因到其它剧的用户在该剧中的收入)',
--   `invest_pay_income` decimal(20,10) DEFAULT NULL COMMENT '投放充值收入',
--   `invest_ad_income` decimal(20,10) DEFAULT NULL COMMENT '投放广告收入',
--   `spend` decimal(20,10) NOT NULL DEFAULT '0.0000000000' COMMENT '投放消耗',
--   `pay_user_count` int NOT NULL DEFAULT '0' COMMENT '充值人数',
--   `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
--   `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
--   PRIMARY KEY (`id`),
--   UNIQUE KEY `idx_dt_short_play_id` (`dt`,`short_play_id`) USING BTREE,
--   KEY `hi_short_play_report_v3_dt_IDX` (`dt`) USING BTREE,
--   KEY `hi_short_play_report_v3_short_play_id_IDX` (`short_play_id`) USING BTREE
-- ) ENGINE=InnoDB AUTO_INCREMENT=252441 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='剧集统计报表v3'


insert overwrite ads.`ads_bs_short_play_report_v3` PARTITION(dt='${date_var}')

with tmp_bs_short_play_report_v3_t1  as
(
    select
        ifnull(a.short_play_id,0) as short_play_id,
        sum(if((a.campaign_id is null or a.campaign_id = '')  and (a.order_type is null or a.order_type < 3), dollar, 0)) as iap_income_natural,
        sum(if((a.campaign_id != '' and (c.short_play_id is null or c.short_play_id != a.short_play_id))  and (a.order_type is null or a.order_type < 3), dollar, 0)) as iap_income_other,
        sum(if((a.campaign_id is null or a.campaign_id = '')  and a.order_type > 2, dollar, 0)) as h5_income_natural,
        sum(if((a.campaign_id != '' and (c.short_play_id is null or c.short_play_id != a.short_play_id))   and a.order_type > 2, dollar, 0)) as h5_income_other
    from  (
        select
        *,
        pay_amt dollar
        from  dwm.dwm_trade_user_order_1d
    )  a
    left join dim.dim_user_account_view     b on   b.user_id = a.user_id
    left join dim.dim_mg_campaign_info_view c on   ifnull(a.campaign_id,'') = ifnull(c.campaign_id,'')
    left join dim.dim_white_device_view d on   b.device_code = d.device_code or b.user_id = d.user_id
    where   a.dt= to_date('${date_var}')
    and a.order_status in (2 , 5)
    and (d.device_code is null or d.user_id is null)
    group by
        ifnull(a.short_play_id,0)
)



,tmp_bs_short_play_report_v3_t2  as
(
    select
        ifnull(c.short_play_id,0) as short_play_id,
        sum(if(a.campaign_id != '' and (a.order_type is null or a.order_type < 3), dollar, 0)) as iap_income_match,
        sum(if(a.campaign_id != '' and a.order_type > 2, dollar, 0)) as h5_income_match
    from
        (
        select
        *,
        pay_amt dollar
        from  dwm.dwm_trade_user_order_1d
    )  a
            left join dim.dim_user_account_view b on
            b.user_id = a.user_id
            left join dim.dim_mg_campaign_info_view c on
            ifnull(a.campaign_id,'') = ifnull(c.campaign_id,'')
    left join dim.dim_white_device_view d on   b.device_code = d.device_code or b.user_id = d.user_id
    where
          a.dt= to_date('${date_var}')
        and a.order_status in (2 , 5)
        and (d.device_code is null or d.user_id is null)
    group by
        ifnull(c.short_play_id,0)
)






,tmp_bs_short_play_report_v3_t3  as
(
    select
        ifnull(a.short_play_id,0) short_play_id,
        sum(if(a.campaign_id is null or a.campaign_id = '', dollar, 0)) as subscription_income_natural,
        sum(if(a.campaign_id != '' and (c.short_play_id is null or c.short_play_id != a.short_play_id), dollar, 0)) as subscription_income_other
    from(
        select
        *,
        pay_amt dollar
        from  dwm.dwm_trade_user_subscribe_1d
    ) a
    left join dim.dim_user_account_view b on  b.user_id = a.user_id
    left join dim.dim_mg_campaign_info_view c on   ifnull(a.campaign_id,'') = ifnull(c.campaign_id,'')
    left join dim.dim_white_device_view d on   b.device_code = d.device_code or b.user_id = d.user_id
    where a.dt = to_date('${date_var}')
        and a.status in (1,2,5)
        and (d.device_code is null or d.user_id is null)
    group by
        ifnull(a.short_play_id,0)
)






,tmp_bs_short_play_report_v3_t4  as
(
    select
        ifnull(c.short_play_id,0) as short_play_id,
        sum(if(a.campaign_id != '' , dollar, 0)) as subscription_income_match
    from  (
        select
        *,
        pay_amt dollar
        from  dwm.dwm_trade_user_subscribe_1d
    ) a
    left join dim.dim_user_account_view b on  b.user_id = a.user_id
    left join dim.dim_mg_campaign_info_view c on  ifnull(a.campaign_id,'') = ifnull(c.campaign_id,'')
    left join dim.dim_white_device_view d on   b.device_code = d.device_code or b.user_id = d.user_id
    where  a.dt = to_date('${date_var}')
        and a.status in (1,2,5)
        and (d.device_code is null or d.user_id is null)
    group by
    ifnull(c.short_play_id,0)
)




,tmp_bs_short_play_report_v3_t5  as
(
    SELECT
           ifnull(hsp.short_play_id,0) as short_play_id,
           sum(if(hel.campaign_id is null or hel.campaign_id = '', hel.dollar, 0)) as iaa_income_natural,
           sum(if(hel.campaign_id != '' and (hc.short_play_id is null or hc.short_play_id = 0 or hc.short_play_id != hsp.short_play_id), hel.dollar, 0)) as iaa_income_other,
           sum(if(hel.campaign_id is null or hel.campaign_id = '', hel.dollar * ifnull(rate.rate,1) , 0)) as iaa_income_natural_fix,
           sum(if(hel.campaign_id != '' and (hc.short_play_id is null or hc.short_play_id = 0 or hc.short_play_id != hsp.short_play_id), hel.dollar  * rate * rate, 0)) as iaa_income_other_fix
       FROM
           (
               select
                   DISTINCT dt,
                            country_code,
                            ecpm       as dollar,
                            ad_unit_id ,
                            short_play_code,
                            campaign_id,
                            user_id
               from
                   dwm.dwm_ad_user_ad_revenue_1d
               where  dt = to_date('${date_var}')
                 AND ecpm > 0
           ) hel
           LEFT JOIN dim.dim_mg_campaign_info_view hc on
           ifnull(hel.campaign_id,'') = ifnull(hc.campaign_id,'')
           LEFT JOIN dim.dim_short_play_id_info hsp on hsp.short_play_code = hel.short_play_code
           left join dim.dim_admob_amt_fix_rate_info  rate on hel.dt = rate.dt and hel.country_code = rate.country_code and hel.ad_unit_id = rate.ad_unit
       GROUP BY
           ifnull(hsp.short_play_id,0)
)






,tmp_bs_short_play_report_v3_t6  as
(
      SELECT
           ifnull(hc.short_play_id,0) as short_play_id,
           sum(if(hel.campaign_id != '' , hel.dollar, 0)) as iaa_income_match,
           sum(if(hel.campaign_id != '' , hel.dollar * ifnull(rate.rate,1), 0)) as iaa_income_match_fix
       FROM
           (
               select
                   DISTINCT dt,
                           country_code,
                           ecpm as dollar,
                           ad_unit_id as ad_unit_id,
                           short_play_code,
                           campaign_id,
                           user_id
               from  dwm.dwm_ad_user_ad_revenue_1d final
               where dt = to_date('${date_var}')
                 AND ecpm > 0
           ) hel
           LEFT JOIN dim.dim_mg_campaign_info_view hc on   ifnull(hel.campaign_id,'') = ifnull(hc.campaign_id,'')
           left join dim.dim_admob_amt_fix_rate_info   rate on hel.dt = rate.dt and hel.country_code = rate.country_code and hel.ad_unit_id = rate.ad_unit
       GROUP BY
           ifnull(hc.short_play_id,0)
)






,tmp_bs_short_play_report_v3_t7 as
(
    select
        ifnull(b.short_play_id,0) short_play_id,
        sum(report.all_pay) as invest_pay_income,
        sum(report.all_ad_income_fix) as invest_ad_income,
        sum(report.spend) as spend
    from
        (
            select all_pay,all_ad_income_fix,spend,campaign_id
            from ads.ads_bs_day_report_v3
            where
                dt = to_date('${date_var}')
            and campaign_id != ''
        ) report
        left join dim.dim_mg_campaign_info_view b on
        ifnull(report.campaign_id,'') = ifnull(b.campaign_id,'')
    group by
        ifnull(b.short_play_id,0)
)







--  CREATE TABLE ads.`ads_bs_short_play_report_v3` (
--   `dt`                   date       NOT NULL COMMENT '日期',
--   `short_play_id`               bigint     NOT NULL COMMENT '短剧Id',
--   `iap_income_match`            double         NULL COMMENT '端内IAP收入（归因到该剧的用户在该端内的所有收入）',
--   `iap_income_natural`          double         NULL COMMENT '端内IAP收入（自然用户在该剧中的收入）',
--   `iap_income_other`            double         NULL COMMENT '端内IAP收入(归因到其它剧的用户在该剧中的收入)',
--   `iaa_income_match`            double         NULL COMMENT '端内IAA收入（归因到该剧的用户在该端内的所有收入）',
--   `iaa_income_natural`          double         NULL COMMENT '端内IAA收入(自然用户在该剧中的收入）',
--   `iaa_income_other`            double         NULL COMMENT '端内IAA收入 (归因到其它剧的用户在该剧中的收入)',
--   `subscription_income_match`   double         NULL COMMENT '端内订阅收入（归因到该剧的用户在该端内的所有收入）',
--   `subscription_income_natural` double         NULL COMMENT '端内订阅收入（自然用户在该剧中的收入）',
--   `subscription_income_other`   double         NULL COMMENT '端内订阅收入(归因到其它剧的用户在该剧中的收入)',
--   `h5_income_match`             double         NULL COMMENT 'H5支付收入（归因到该剧的用户在该端内的所有收入）',
--   `h5_income_natural`           double         NULL COMMENT 'H5支付收入（自然用户在该剧中的收入）',
--   `h5_income_other`             double         NULL COMMENT 'H5支付收入 (归因到其它剧的用户在该剧中的收入)',
--   `invest_pay_income`           double         NULL COMMENT '投放充值收入',
--   `invest_ad_income`            double         NULL COMMENT '投放广告收入',
--   `spend`                       double         NULL COMMENT '投放消耗',
--   `pay_user_count`              int            NULL COMMENT '充值人数',
--   `create_time`                 datetime       NULL COMMENT '创建时间',
--   `update_time`                 datetime       NULL COMMENT '更新时间'
-- )
-- PRIMARY KEY(`dt`,`short_play_id`)
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(dt, short_play_id);







select
to_date('${date_var}') dt
,coalesce(t1.short_play_id,t2.short_play_id,t3.short_play_id,t4.short_play_id,t5.short_play_id,t6.short_play_id,t7.short_play_id,0)  short_play_id
,ifnull(max(t2.iap_income_match),0)
,ifnull(max(t1.iap_income_natural),0)
,ifnull(max(t1.iap_income_other),0)
,ifnull(max(t6.iaa_income_match),0)
,ifnull(max(t5.iaa_income_natural),0)
,ifnull(max(t5.iaa_income_other),0)
,ifnull(max(t4.subscription_income_match),0)
,ifnull(max(t3.subscription_income_natural),0)
,ifnull(max(t3.subscription_income_other),0)
,ifnull(max(t2.h5_income_match),0)
,ifnull(max(t1.h5_income_natural),0)
,ifnull(max(t1.h5_income_other),0)
,ifnull(max(t7.invest_pay_income),0)
,ifnull(max(t7.invest_ad_income),0)
,ifnull(max(t7.spend),0)
,null pay_user_count
,'2024-09-06 14:21:00'  create_time
,now()  update_time
from tmp_bs_short_play_report_v3_t1 t1
full join  tmp_bs_short_play_report_v3_t2  t2  on t1.short_play_id = t2.short_play_id
full join  tmp_bs_short_play_report_v3_t3  t3  on t1.short_play_id = t3.short_play_id
full join  tmp_bs_short_play_report_v3_t4  t4  on t1.short_play_id = t4.short_play_id
full join  tmp_bs_short_play_report_v3_t5  t5  on t1.short_play_id = t5.short_play_id
full join  tmp_bs_short_play_report_v3_t6  t6  on t1.short_play_id = t6.short_play_id
full join  tmp_bs_short_play_report_v3_t7  t7  on t1.short_play_id = t7.short_play_id

group by
coalesce(t1.short_play_id,t2.short_play_id,t3.short_play_id,t4.short_play_id,t5.short_play_id,t6.short_play_id,t7.short_play_id,0)