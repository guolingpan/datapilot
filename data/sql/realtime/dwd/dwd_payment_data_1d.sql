
/*
-- drop table if exists dwd.dwd_payment_data_1d;
 CREATE TABLE dwd.dwd_payment_data_1d (
  campaign_id string,
  dt date,
  country_code string,
  all_pay DECIMAL(20,5),
  all_order DECIMAL(20,5),
  all_subscription DECIMAL(20,5),
  new_user_pay DECIMAL(20,5),
  new_user_order DECIMAL(20,5),
  new_user_subscription DECIMAL(20,5),
  pay_user_count int,
  order_user_count int,
  subscription_user_count int,
  new_user_pay_count int,
  new_user_order_count int,
  new_user_subscription_count int,
  all_subscription_net DECIMAL(20,5),
  new_user_subscription_net DECIMAL(20,5)
 )
     PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`country_code`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
*/






INSERT overwrite dwd.dwd_payment_data_1d PARTITION(dt='${date_var}')
select campaign_id,dt,country_code,
       sum(all_pay),sum(all_order),sum(all_subscription),sum(new_user_pay),
       sum(new_user_order),sum(new_user_subscription),sum(pay_user_count),sum(order_user_count),
       sum(subscription_user_count),sum(new_user_pay_count),sum(new_user_order_count),sum(new_user_subscription_count),
       sum(all_subscription_net),sum(new_user_subscription_net) from
    (select
         hi_ad_match.campaign_id  as campaign_id,
         '${date_var}' as dt,
         hi_user.country_code as country_code,
         sum(dollar) as all_pay, -- 总支付金额
         sum(order_dollar) as all_order, -- 总充值金额
         sum(subscription_dollar) as all_subscription, -- 总订阅金额
         sum(case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.dollar else 0 end) as new_user_pay, -- 新用户支付金额
         sum(case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.order_dollar else 0 end) as new_user_order, -- 新用户充值金额
         sum(case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.subscription_dollar else 0 end) as new_user_subscription, -- 新用户订阅金额
         count(distinct t.user_id) as pay_user_count, -- 支付用户数
         count(distinct t.order_user_id) as order_user_count, -- 充值用户数
         count(distinct t.subscription_user_id) as subscription_user_count, -- 订阅用户数
         count(distinct case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.user_id else null end)  as new_user_pay_count, -- 支付新用户数
         count(distinct case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.order_user_id else null end)  as new_user_order_count, -- 充值新用户数
         count(distinct case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.subscription_user_id else null end)  as new_user_subscription_count, -- 订阅新用户数
         sum(t.subscription_net) as all_subscription_net, -- 扣通道费后总订阅金额
         sum(case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.subscription_net else 0 end) as new_user_subscription_net -- 扣通道费后新用户订阅金额
     from (
              select user_id, dollar ,CONVERT_TZ(pay_time, '+00:00',  '+08:00') as pay_time, dollar as order_dollar, user_id as order_user_id,0 as subscription_dollar, null as subscription_user_id,
                     0 as subscription_net
              from ods.ods_bs_order
              where CONVERT_TZ(pay_time, '+00:00',  '+08:00') >= '${date_var}'   and  CONVERT_TZ(pay_time, '+00:00',  '+08:00') <  date_add('${date_var}', INTERVAL 1 DAY) and   order_status in (2 ,5)   and is_test = 2
              union  all
              select user_id,real_dollar as dollar , CONVERT_TZ(create_time, '+00:00',  '+08:00') as pay_time,
                     0 as order_dollar, null as order_user_id,real_dollar as subscription_dollar, user_id as subscription_user_id,
                     real_dollar_net as subscription_net
              from ods.ods_bs_subscription_user
              where create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and
                  create_time <  CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00') and  status in (1,2,5)   and is_test = 2
          ) t
              left outer join ods.ods_bs_user hi_user on hi_user.user_id = t.user_id
              left outer join ods.ods_bs_ad_match  hi_ad_match on hi_ad_match.user_id = t.user_id and hi_ad_match.is_stat_report = 1
              left anti join ods.ods_bs_white_device hi_white_device on hi_white_device.device_code = hi_user.device_code OR hi_white_device.user_id = hi_user.id
     group by
         hi_user.country_code,
         hi_ad_match.campaign_id) t7
group by campaign_id,dt,country_code