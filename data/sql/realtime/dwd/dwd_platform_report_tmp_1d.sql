
/*

 drop table if exists dwd.dwd_platform_report_tmp_1d;
 CREATE TABLE dwd.dwd_platform_report_tmp_1d (
   platform int,
   dt date,
   country_code string,
   active_user_count int,
   pv int,
   button_clicks int,
   spend DECIMAL(20,5),
   clicks int,
   gross_impressions int,
   impressions int,
   new_user_count int,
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
   new_user_subscription_count int
 )
     PARTITION BY date_trunc('day', dt)
 DISTRIBUTED BY HASH (country_code) BUCKETS 1
 PROPERTIES (
   "compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
 );
*/



insert overwrite dwd.dwd_platform_report_tmp_1d PARTITION(dt='${date_var}')
select ifnull(coalesce(t1.platform,t2.platform,t3.platform,t4.platform,t5.platform),0) as platform,
       '${date_var}' as dt,
       ifnull(coalesce(t1.country_code,t2.country_code,t3.country_code,t4.country_code,t5.country_code),0) as country_code,
       active_user_count,pv,button_clicks,spend,clicks,gross_impressions,impressions,
       new_user_count,all_pay,all_order,all_subscription,new_user_pay,new_user_order,new_user_subscription,
       pay_user_count,order_user_count,subscription_user_count,new_user_pay_count,new_user_order_count,new_user_subscription_count
from
    (select
         hu.platform as platform,country_code,count(distinct t.user_code) as active_user_count
     from
         (SELECT uid as user_code FROM src.src_app_event_all
          WHERE event_name IN ('active_user', 'app_launch', 'app_start','interactive','interactive_by_push')
            AND day = '${date_var}'group by uid) t
             LEFT JOIN
         (select  user_id as user_code, country_code, platform from ods.ods_bs_user
         ) hu ON t.user_code= ifnull(hu.user_code,0)
     group by hu.platform, country_code) t1
        full join
    (select country_code,platform,sum(pv) as pv,sum(button_clicks) as button_clicks from
        ( select
             t.country_code as country_code,
             case when t.platform = 'iOS' then 2 else 1 end  as platform,
             sum(case when event_type = 1 then 1 else 0 end) as pv,
             sum(case when event_type = 2 then 1 else 0 end) as button_clicks
         from ods.ods_mg_click_ad_lp t
         where  to_date(hours_add(t.create_time,8)) = '${date_var}'
         group by
             t.country_code,t.platform ) t1
     group by country_code,platform) t2
    on t1.platform = t2.platform and t1.country_code = t2.country_code
        full join
    (
     select
         case when hi_campaign.`system` = 'ios' then 2 else 1 end as platform,
         report.country_code as country_code,
         sum(ifnull(spend,0)) as spend,sum(ifnull(clicks,0)) as clicks,
         sum(ifnull(gross_impressions,0)) as gross_impressions,
         sum(ifnull(impressions,0)) as impressions
     from (select campaign_id,country_code, spend,clicks,gross_impressions,impressions
           from ods.ods_mg_ad_daily_report
           where stat_time_day = '${date_var}' ) report
              left join ods.ods_mg_campaign  hi_campaign
              on report.campaign_id = hi_campaign.campaign_id
     group by platform,country_code ) t3
    on t1.platform = t3.platform and t1.country_code = t3.country_code
        full join
    (    select
         t.country_code as country_code,ifnull(t.platform,0) as platform,count(t.user_id) as new_user_count
     from ods.ods_bs_user t
     where
    t.create_time >='${date_var}'  and t.create_time <  date_add('${date_var}', INTERVAL 1 DAY)
     group by
       1,2) t4
    on t1.platform = t4.platform and t1.country_code = t4.country_code
        full join
    (select
        hi_user.country_code as country_code,
         ifnull(hi_user.platform,0) as platform,
         sum(dollar) as all_pay,
         sum(order_dollar) as all_order,
         sum(subscription_dollar) as all_subscription,
         sum(case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.dollar else 0 end) as new_user_pay,
         sum(case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.order_dollar else 0 end) as new_user_order,
         sum(case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.subscription_dollar else 0 end) as new_user_subscription,
         count(distinct t.user_id) as pay_user_count,
         count(distinct t.order_user_id) as order_user_count,
         count(distinct t.subscription_user_id) as subscription_user_count,
         count(distinct case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.user_id else null end)  as new_user_pay_count,
         count(distinct case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.order_user_id else null end)  as new_user_order_count,
         count(distinct case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.subscription_user_id else null end)  as new_user_subscription_count
     from (
               select user_id, dollar ,CONVERT_TZ(pay_time, '+00:00',  '+08:00') as pay_time, dollar as order_dollar, user_id as order_user_id,0 as subscription_dollar, null as subscription_user_id
              from ods.ods_bs_order
              where CONVERT_TZ(pay_time, '+00:00',  '+08:00') >= '${date_var}'   and  CONVERT_TZ(pay_time, '+00:00',  '+08:00') <  date_add('${date_var}', INTERVAL 1 DAY) and   order_status in (2 ,5)   and is_test = 2
              union all
              select user_id,real_dollar as dollar , CONVERT_TZ(create_time, '+00:00',  '+08:00') as pay_time,
                     0 as order_dollar, null as order_user_id,real_dollar as subscription_dollar, user_id as subscription_user_id
              from ods.ods_bs_subscription_user
              where create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and
                  create_time <  CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00') and  status in (1,2,5)   and is_test = 2
          ) t
              left outer join ods.ods_bs_user hi_user on hi_user.user_id = t.user_id
              left anti join ods.ods_bs_white_device hi_white_device on hi_white_device.device_code = hi_user.device_code OR hi_white_device.user_id = hi_user.user_id
     group by
         hi_user.country_code,
         platform) t5
    on t1.platform = t5.platform and t1.country_code = t5.country_code;
