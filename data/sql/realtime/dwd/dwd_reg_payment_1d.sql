

--  drop table if exists dwd.dwd_reg_payment_1d;
-- CREATE TABLE dwd.dwd_reg_payment_1d (
--   `reg_date` date COMMENT '注册日期',
--   `dt` date COMMENT '统计日期',
--   `country_code` string COMMENT '投放国家',
--   `campaign_id` string COMMENT '推广系列Id',
--   `all_pay` DECIMAL(20,5) COMMENT '内购+订阅收入',
--   `all_order` DECIMAL(20,5) COMMENT '内购收入',
--   `all_subscription` DECIMAL(20,5) COMMENT '订阅收入',
--   `all_subscription_net` DECIMAL(20,5) COMMENT '订阅净收入'
-- )
--     PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH (country_code)
-- PROPERTIES (
--     "enable_persistent_index" = "true"
-- );





INSERT OVERWRITE dwd.dwd_reg_payment_1d PARTITION(dt='${date_var}')
select
    date( CONVERT_TZ(ods_bs_user.create_time,  '+00:00', '+08:00')) as reg_date,
    '${date_var}' as dt,
    ods_bs_user.country_code as country_code,
    ods_bs_ad_match.campaign_id  as campaign_id,
    sum(dollar) as all_pay,
    sum(order_dollar) as all_order,
    sum(subscription_dollar) as all_subscription,
    sum(t.subscription_net) as all_subscription_net
from (
         select user_id, dollar ,CONVERT_TZ(pay_time, '+00:00',  '+08:00') as pay_time, dollar as order_dollar, user_id as order_user_id,0 as subscription_dollar, null as subscription_user_id,
                0 as subscription_net
         from ods.ods_bs_order
         where CONVERT_TZ(pay_time, '+00:00',  '+08:00') >= '${date_var}'   and  CONVERT_TZ(pay_time, '+00:00',  '+08:00') < date_add('${date_var}', INTERVAL 1 DAY) and   order_status in (2 ,5)   and is_test = 2
         union all
         select user_id,real_dollar as dollar , CONVERT_TZ(create_time, '+00:00',  '+08:00') as pay_time,
                0 as order_dollar, null as order_user_id,real_dollar as subscription_dollar, user_id as subscription_user_id,
                real_dollar_net as subscription_net
         from ods.ods_bs_subscription_user
         where create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and
             create_time <  CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00') and  status in (1,2,5)   and is_test = 2
     ) t
         left outer join ods.ods_bs_user on ods_bs_user.user_id = t.user_id
         left outer join ods.ods_bs_ad_match on ods_bs_ad_match.user_id = t.user_id and ods_bs_ad_match.is_stat_report = 1
         left anti join ods.ods_bs_white_device on ods_bs_white_device.device_code = ods_bs_user.device_code OR ods_bs_white_device.user_id = ods_bs_user.user_id
group by
    reg_date,
    dt,
    ods_bs_user.country_code,
    ods_bs_ad_match.campaign_id