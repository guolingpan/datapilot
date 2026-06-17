INSERT overwrite ads.ads_bs_natural_user_short_play_stats_v3_bak PARTITION(dt='${date_var}')
select '${date_var}' as dt,country_code,short_play_id,sum(all_income),sum(all_pay),sum(all_ad_income),sum(new_user_income),
       sum(new_user_pay),sum(new_ad_income),sum(new_user_count),sum(new_user_pay_count),sum(pay_user_count),sum(all_order),sum(all_subscription),
       sum(new_user_order),sum(new_user_subscription),sum(order_user_count),sum(subscription_user_count),sum(new_user_order_count),sum(new_user_subscription_count),
       now(),now(),sum(all_income_fix),sum(all_ad_income_fix),sum(new_user_income_fix),sum(new_ad_income_fix),
       platform,sum(subscription_refund_count),sum(new_user_subscription_refund_count)
from
    (select ifnull(coalesce(t1.country_code,t2.country_code,t3.country_code,t4.country_code),0) as country_code,
            ifnull(coalesce(t1.short_play_id,t2.short_play_id,t3.short_play_id,t4.short_play_id),0) as short_play_id,
            (ifnull(all_pay,0)+ifnull(all_ad_income,0)) as all_income,
            ifnull(all_pay,0) as all_pay,
            ifnull(all_ad_income,0) as all_ad_income,
            (ifnull(new_user_pay,0)+ifnull(new_ad_income,0)) as new_user_income,
            ifnull(new_user_pay,0) as new_user_pay,
            ifnull(new_ad_income,0) as new_ad_income,
            ifnull(new_user_count,0) as new_user_count,
            ifnull(new_user_pay_count,0) as new_user_pay_count,
            ifnull(pay_user_count,0) as pay_user_count,
            ifnull(all_order,0) as all_order,
            ifnull(all_subscription,0) as all_subscription,
            ifnull(new_user_order,0) as new_user_order,
            ifnull(new_user_subscription,0) as new_user_subscription,
            ifnull(order_user_count,0) as order_user_count,
            ifnull(subscription_user_count,0) as subscription_user_count,
            ifnull(new_user_order_count,0) as new_user_order_count,
            ifnull(new_user_subscription_count,0) as new_user_subscription_count,
            (ifnull(all_pay,0)+ifnull(all_ad_income_fix,0)) as all_income_fix,
            ifnull(all_ad_income_fix,0) as all_ad_income_fix,
            (ifnull(new_user_pay,0)+ifnull(new_ad_income_fix,0)) as new_user_income_fix,
            ifnull(new_ad_income_fix,0) as new_ad_income_fix,
            ifnull(coalesce(t1.platform,t2.platform,t3.platform,t4.platform),0) as platform,
            ifnull(subscription_refund_count,0) as subscription_refund_count,
            ifnull(new_user_subscription_refund_count,0) as new_user_subscription_refund_count
     from
         (select
              ods_bs_user.country_code as country_code,
              ods_bs_user.short_play_id  as short_play_id,
              sum(dollar) as all_pay,
              sum(order_dollar) as all_order,
              sum(subscription_dollar) as all_subscription,
              sum(case when date( CONVERT_TZ(ods_bs_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.dollar else 0 end) as new_user_pay,
              sum(case when date( CONVERT_TZ(ods_bs_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.order_dollar else 0 end) as new_user_order,
              sum(case when date( CONVERT_TZ(ods_bs_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.subscription_dollar else 0 end) as new_user_subscription,
              count(distinct t.user_id) as pay_user_count,
              count(distinct t.order_user_id) as order_user_count,
              count(distinct t.subscription_user_id) as subscription_user_count,
              count(distinct case when date( CONVERT_TZ(ods_bs_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.user_id else null end)  as new_user_pay_count,
              count(distinct case when date( CONVERT_TZ(ods_bs_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.order_user_id else null end)  as new_user_order_count,
              count(distinct case when date( CONVERT_TZ(ods_bs_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.subscription_user_id else null end)  as new_user_subscription_count,
              t.platform
          from (
                   select user_id, dollar ,CONVERT_TZ(pay_time, '+00:00',  '+08:00') as pay_time, dollar as order_dollar, user_id as order_user_id,0 as subscription_dollar, null as subscription_user_id
                        ,campaign_id,platform,ad_match_id
                   from ods.ods_bs_order
                   where CONVERT_TZ(pay_time, '+00:00',  '+08:00') >= '${date_var}'   and  CONVERT_TZ(pay_time, '+00:00',  '+08:00') <  date_add('${date_var}', INTERVAL 1 DAY) and  order_status in (2 ,5) and is_test = 2
                   union all
                   select user_id,real_dollar as dollar , CONVERT_TZ(create_time, '+00:00',  '+08:00') as pay_time,
                          0 as order_dollar, null as order_user_id,real_dollar as subscription_dollar, user_id as subscription_user_id
                           ,campaign_id,platform,ad_match_id
                   from ods.ods_bs_subscription_user
                   where create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and
                       create_time < CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00') and status in (1,2,5) and is_test = 2
               ) t
                   left outer join ods.ods_bs_user on ods_bs_user.user_id = t.user_id
                   left outer join ods.ods_bs_ad_match on ods_bs_ad_match.id = t.ad_match_id
                   left anti join ods.ods_bs_white_device on ods_bs_white_device.device_code = ods_bs_user.device_code OR ods_bs_white_device.user_id = ods_bs_user.user_id
          where ods_bs_ad_match.campaign_id is null
          group by
              ods_bs_user.country_code,
              ods_bs_user.short_play_id,
              t.platform) t1
             full join
         (select
              ods_bs_user.country_code as country_code,
              ods_bs_user.short_play_id  as short_play_id,
              count(distinct t.user_id) as subscription_refund_count,
              count(distinct case when date( CONVERT_TZ(ods_bs_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.user_id else null end)  as new_user_subscription_refund_count,
              t.platform
          from (
                   select  CONVERT_TZ(create_time, '+00:00',  '+08:00') as pay_time, user_id
                        ,campaign_id,platform,ad_match_id
                   from ods.ods_bs_subscription_user
                   where create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and
                       create_time <  CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00') and status in (4,5) and is_test = 2
               ) t
                   left outer join ods.ods_bs_user on ods_bs_user.user_id = t.user_id
                   left outer join ods.ods_bs_ad_match on ods_bs_ad_match.id = t.ad_match_id
                   left anti join  ods.ods_bs_white_device on ods_bs_white_device.device_code = ods_bs_user.device_code OR ods_bs_white_device.user_id = ods_bs_user.user_id
          where ods_bs_ad_match.campaign_id is null
          group by
              ods_bs_user.country_code,
              ods_bs_user.short_play_id,
              t.platform) t2
         on t1.country_code = t2.country_code and t1.short_play_id = t2.short_play_id and t1.platform = t2.platform
             full join
         (select
              t.country_code as country_code,
              t.short_play_id  as short_play_id,
              count(distinct t.user_id ) as new_user_count,
              ifnull(t.platform,0) as platform
          from ods.ods_bs_user t
                   left outer join ods.ods_bs_ad_match on ods_bs_ad_match.user_id = t.user_id
          where
              t.create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')
            and t.create_time <  CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00')
            and campaign_id is null
          group by
              t.country_code,
              t.short_play_id,
              t.platform) t3
         on t1.country_code = t3.country_code and t1.short_play_id = t3.short_play_id and t1.platform = t3.platform
             full join (select * from dwd.dwd_natural_ad_fix_1d where dt='${date_var}') t4
                       on t1.country_code = t4.country_code and t1.short_play_id = t4.short_play_id and t1.platform = t4.platform) t5
group by dt,country_code,short_play_id,platform;