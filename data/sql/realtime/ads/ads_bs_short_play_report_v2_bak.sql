
--  drop table if exists ads.ads_bs_short_play_report_v2;
-- CREATE TABLE ads.ads_bs_short_play_report_v2 (
--   `dt` date  COMMENT '日期',
--   `short_play_id` bigint  COMMENT '短剧Id',
--   `iap_income_match` decimal(20,10)  COMMENT '端内IAP收入（归因到该剧的用户在该端内的所有收入）',
--   `iap_income_natural` decimal(20,10)  COMMENT '端内IAP收入（自然用户在该剧中的收入）',
--   `iap_income_other` decimal(20,10)  COMMENT '端内IAP收入(归因到其它剧的用户在该剧中的收入)',
--   `iaa_income_match` decimal(20,10)  COMMENT '端内IAA收入（归因到该剧的用户在该端内的所有收入）',
--   `iaa_income_natural` decimal(20,10)  COMMENT '端内IAA收入(自然用户在该剧中的收入）',
--   `iaa_income_other` decimal(20,10)  COMMENT '端内IAA收入 (归因到其它剧的用户在该剧中的收入)',
--   `subscription_income_match` decimal(20,10)  COMMENT '端内订阅收入（归因到该剧的用户在该端内的所有收入）',
--   `subscription_income_natural` decimal(20,10)  COMMENT '端内订阅收入（自然用户在该剧中的收入）',
--   `subscription_income_other` decimal(20,10)  COMMENT '端内订阅收入(归因到其它剧的用户在该剧中的收入)',
--   `h5_income_match` decimal(20,10)  COMMENT 'H5支付收入（归因到该剧的用户在该端内的所有收入）',
--   `h5_income_natural` decimal(20,10)  COMMENT 'H5支付收入（自然用户在该剧中的收入）',
--   `h5_income_other` decimal(20,10)  COMMENT 'H5支付收入 (归因到其它剧的用户在该剧中的收入)',
--   `invest_pay_income` decimal(20,10)  COMMENT '投放充值收入',
--   `invest_ad_income` decimal(20,10)  COMMENT '投放广告收入',
--   `spend` decimal(20,10)  COMMENT '投放消耗',
--   `create_time` datetime  COMMENT '创建时间',
--   `update_time` datetime  COMMENT '更新时间'
-- )PARTITION BY date_trunc('day', dt)
-- PROPERTIES (
--     "enable_persistent_index" = "true"
-- );



INSERT overwrite ads.ads_bs_short_play_report_v2_bak PARTITION(dt='${date_var}')
select '${date_var}' as dt,short_play_id,
       sum(iap_income_match),sum(iap_income_natural),sum(iap_income_other),
       sum(iaa_income_match),sum(iaa_income_natural),sum(iaa_income_other),
       sum(subscription_income_match),sum(subscription_income_natural),sum(subscription_income_other),
       sum(h5_income_match),sum(h5_income_natural),sum(h5_income_other),
       sum(invest_pay_income),sum(invest_ad_income),sum(spend),now(),now()
from
    (select ifnull(coalesce(t1.short_play_id,t2.short_play_id,t3.short_play_id,t4.short_play_id,t5.short_play_id,t6.short_play_id,t7.short_play_id),0) as short_play_id,
            ifnull(iap_income_match,0.00000) as iap_income_match,ifnull(iap_income_natural,0.00000) as iap_income_natural,ifnull(iap_income_other,0.00000) as iap_income_other,
            ifnull(iaa_income_match,0.00000) as iaa_income_match,ifnull(iaa_income_natural,0.00000) as iaa_income_natural,ifnull(iaa_income_other,0.00000) as iaa_income_other,
            ifnull(subscription_income_match,0.00000) as subscription_income_match,ifnull(subscription_income_natural,0.00000) as subscription_income_natural,
            ifnull(subscription_income_other,0.00000) as subscription_income_other,
            ifnull(h5_income_match,0.00000) as h5_income_match,ifnull(h5_income_natural,0.00000) as h5_income_natural, ifnull(h5_income_other,0.00000) as h5_income_other,
            ifnull(invest_pay_income,0.00000) as invest_pay_income,ifnull(invest_ad_income,0.00000) as invest_ad_income,ifnull(spend,0.00000) as spend
     from
         (select
              ods_bs_order.short_play_id as short_play_id,
              sum(if((ods_bs_ad_match.campaign_id is null or ods_bs_ad_match.campaign_id = '')
                         and (ods_bs_order.order_type is null or ods_bs_order.order_type < 3), dollar, 0)) as iap_income_natural,
              sum(if((ods_bs_ad_match.campaign_id != '' and (ods_mg_campaign.short_play_id is null or ods_mg_campaign.short_play_id != ods_bs_order.short_play_id))
                         and (ods_bs_order.order_type is null or ods_bs_order.order_type < 3), dollar, 0)) as iap_income_other,
              sum(if((ods_bs_ad_match.campaign_id is null or ods_bs_ad_match.campaign_id = '')
                         and ods_bs_order.order_type > 2, dollar, 0)) as h5_income_natural,
              sum(if((ods_bs_ad_match.campaign_id != '' and (ods_mg_campaign.short_play_id is null or ods_mg_campaign.short_play_id != ods_bs_order.short_play_id))
                         and ods_bs_order.order_type > 2, dollar, 0)) as h5_income_other
          from
              (select * from  ods.ods_bs_order where CONVERT_TZ(pay_time, '+00:00',  '+08:00') >= '${date_var}'
                                             and CONVERT_TZ(pay_time, '+00:00',  '+08:00') < date_add('${date_var}', INTERVAL 1 DAY)
                                             and ods_bs_order.order_status in (2 , 5)
                                             and ods_bs_order.is_test = 2) ods_bs_order
                  left join ods.ods_bs_user on
                  ods_bs_user.user_id = ods_bs_order.user_id
                  left join ods.ods_bs_ad_match on
                  ods_bs_ad_match.user_id = ods_bs_order.user_id
                      and ods_bs_ad_match.is_stat_report = 1
                  left join ods.ods_mg_campaign on
                  ods_bs_ad_match.campaign_id = ods_mg_campaign.campaign_id
                  left anti join ods.ods_bs_white_device
                                 ON ods_bs_white_device.device_code = ods_bs_user.device_code
                                     OR ods_bs_white_device.user_id = ods_bs_user.user_id
          group by
              ods_bs_order.short_play_id) t1
             full join
         (select
              ods_mg_campaign.short_play_id as short_play_id,
              sum(if(ods_bs_ad_match.campaign_id != '' and (ods_bs_order.order_type is null or ods_bs_order.order_type < 3), dollar, 0)) as iap_income_match,
              sum(if(ods_bs_ad_match.campaign_id != '' and ods_bs_order.order_type > 2, dollar, 0)) as h5_income_match
          from
              (select * from  ods.ods_bs_order where CONVERT_TZ(pay_time, '+00:00',  '+08:00') >= '${date_var}'
                                             and CONVERT_TZ(pay_time, '+00:00',  '+08:00') < date_add('${date_var}', INTERVAL 1 DAY)
                                             and ods_bs_order.order_status in (2 , 5)
                                             and ods_bs_order.is_test = 2) ods_bs_order
                  left join ods.ods_bs_user on
                  ods_bs_user.user_id = ods_bs_order.user_id
                  left join ods.ods_bs_ad_match on
                  ods_bs_ad_match.user_id = ods_bs_order.user_id
                      and ods_bs_ad_match.is_stat_report = 1
                  left join ods.ods_mg_campaign on
                  ods_bs_ad_match.campaign_id = ods_mg_campaign.campaign_id
                  left anti join ods.ods_bs_white_device
                                 ON ods_bs_white_device.device_code = ods_bs_user.device_code
                                     OR ods_bs_white_device.user_id = ods_bs_user.user_id
          group by
              ods_mg_campaign.short_play_id) t2
         on t1.short_play_id = t2.short_play_id
             full join
         (select
              ods_bs_subscription_user.short_play_id as short_play_id,
              sum(if(ods_bs_ad_match.campaign_id is null or ods_bs_ad_match.campaign_id = '', dollar, 0)) as subscription_income_natural,
              sum(if(ods_bs_ad_match.campaign_id != '' and (ods_mg_campaign.short_play_id is null or ods_mg_campaign.short_play_id != ods_bs_subscription_user.short_play_id), dollar, 0)) as subscription_income_other
          from
              (select * from ods.ods_bs_subscription_user where  ods_bs_subscription_user.create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and
                  ods_bs_subscription_user.create_time < CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00')
                                                        and ods_bs_subscription_user.status in (1,2,5) and ods_bs_subscription_user.is_test = 2) ods_bs_subscription_user
                  left join ods.ods_bs_user on
                  ods_bs_user.user_id = ods_bs_subscription_user.user_id
                  left join ods.ods_bs_ad_match on
                  ods_bs_ad_match.user_id = ods_bs_subscription_user.user_id
                      and ods_bs_ad_match.is_stat_report = 1
                  left join ods.ods_mg_campaign on
                  ods_bs_ad_match.campaign_id = ods_mg_campaign.campaign_id
                  left anti join ods.ods_bs_white_device
                                 ON ods_bs_white_device.device_code = ods_bs_user.device_code
                                     OR ods_bs_white_device.user_id = ods_bs_user.user_id
          group by
              ods_bs_subscription_user.short_play_id) t3
         on t1.short_play_id = t3.short_play_id
             full join
         (select
              ods_mg_campaign.short_play_id as short_play_id,
              sum(if(ods_bs_ad_match.campaign_id != '' , dollar, 0)) as subscription_income_match
          from
              (select * from ods.ods_bs_subscription_user where  ods_bs_subscription_user.create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and
                  ods_bs_subscription_user.create_time < CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00')
                                                        and ods_bs_subscription_user.status in (1,2,5) and ods_bs_subscription_user.is_test = 2) ods_bs_subscription_user
                  left join ods.ods_bs_user on
                  ods_bs_user.user_id = ods_bs_subscription_user.user_id
                  left join ods.ods_bs_ad_match on
                  ods_bs_ad_match.user_id = ods_bs_subscription_user.user_id
                      and ods_bs_ad_match.is_stat_report = 1
                  left join ods.ods_mg_campaign on
                  ods_bs_ad_match.campaign_id = ods_mg_campaign.campaign_id
                  left anti join ods.ods_bs_white_device
                                 ON ods_bs_white_device.device_code = ods_bs_user.device_code
                                     OR ods_bs_white_device.user_id = ods_bs_user.user_id
          group by
              ods_mg_campaign.short_play_id) t4
         on t1.short_play_id = t4.short_play_id
             full join
         (select
              ods_mg_campaign.short_play_id,
              sum(report.all_pay) as invest_pay_income,
              sum(report.all_ad_income_fix) as invest_ad_income,
              sum(report.spend) as spend
          from
              (
                  select all_pay,all_ad_income_fix,spend,campaign_id
                  from ads.ads_bs_day_report_v2 final
                  where
                      dt = '${date_var}'
                    and campaign_id != ''
              ) report
                  left join ods.ods_mg_campaign on
                  report.campaign_id = ods_mg_campaign.campaign_id
          group by
              ods_mg_campaign.short_play_id) t5
         on t1.short_play_id = t5.short_play_id
             full join (select * from dwd.dwd_iaa_income_1d where dt='${date_var}') t6
                       on t1.short_play_id = t6.short_play_id
             full join (select * from dwd.dwd_iaa_income_match_1d where dt='${date_var}') t7
                       on t1.short_play_id = t7.short_play_id) t
group by short_play_id