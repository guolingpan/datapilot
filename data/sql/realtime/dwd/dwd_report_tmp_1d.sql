
/*
--  drop table if exists dwd.dwd_report_tmp_1d;
 CREATE TABLE dwd.dwd_report_tmp_1d (
   campaign_id string,
   dt date,
   country_code string,
   active_user_count int,
   spend DECIMAL(20,5),
   spend_net DECIMAL(20,5),
   clicks int,
   impressions int,
   gross_impressions int,
   new_user_count int,
   subscription_refund_count int,
   new_user_subscription_refund_count int,
   pv int,
   button_clicks int,
   cost_update_time datetime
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

/*  新版本没有这个表了，
create TEMPORARY table tmp_hi_rebates_config as
select
    channel_name ,
    campaign_regex,
    rebates ,
    ROW_NUMBER() over(PARTITION by channel_name,campaign_regex order by effective_date desc) as rn1,
        ROW_NUMBER() over(PARTITION by channel_name order by effective_date desc) as rn2
from ods.hi_rebates_config hrc
where  effective_date <= '${date_var}'  and expire_date > '${date_var}' and channel_name is not null and channel_name != ''
;
*/

INSERT overwrite dwd.dwd_report_tmp_1d PARTITION(dt='${date_var}')
select campaign_id,dt,country_code,
       sum(active_user_count),sum(spend),sum(spend_net),sum(clicks),sum(impressions),
       sum(gross_impressions),sum(new_user_count),sum(subscription_refund_count),sum(new_user_subscription_refund_count),
       sum(pv),sum(button_clicks),max(cost_update_time) from
    (select
         ifnull(coalesce(t1.campaign_id,t2.campaign_id,t3.campaign_id,t4.campaign_id,t5.campaign_id),0) as campaign_id,
         '${date_var}' as dt,
         ifnull(coalesce(t1.country_code,t2.country_code,t3.country_code,t4.country_code,t5.country_code),0) as country_code,
         t1.active_user_count as active_user_count,t2.spend as spend,t2.spend_net as spend_net,t2.clicks as clicks,
         t2.impressions as impressions,t2.gross_impressions as gross_impressions,new_user_count,subscription_refund_count,
         new_user_subscription_refund_count,pv,button_clicks,t2.update_time as cost_update_time
     from
         (select
              hu.country_code as country_code,
              ham.campaign_id as campaign_id,
              count(t.user_code) as active_user_count from
              (
                  SELECT uid as user_code FROM src.src_app_event_all
                  WHERE event_name IN ('active_user', 'app_launch', 'app_start','interactive','interactive_by_push')
                            AND day = '${date_var}'
                  group by uid
              ) t
                  LEFT JOIN
              (
                  select user_id  as user_code,  user_id, country_code from ods.ods_bs_user final
              ) hu ON t.user_code= ifnull(hu.user_code,0)
                  LEFT JOIN
              (
                  select user_id , campaign_id  from ods.ods_bs_ad_match where is_stat_report = 1
              ) ham ON hu.user_id= ham.user_id
          group by hu.country_code ,  ham.campaign_id) t1
             full join
         (select
              ifnull(country_code,'') country_code,
              ifnull(campaign_id,'') campaign_id,
              sum(spend) as spend,
			  sum(spend) as spend_net,
             -- sum(spend * (1 - coalesce(b.rebates,c.rebates,0.0))) spend_net,
              sum(clicks) as clicks,
              sum(gross_impressions) as gross_impressions,
              sum(impressions) as impressions,
              max(campaign_name) as campaign_name,
              max(update_time) as update_time
          from ods.ods_mg_ad_daily_report  a
                 --   left join tmp_hi_rebates_config b on regexp(a.campaign_name,concat('channel-',trim(b.channel_name))) = 1 and regexp(a.campaign_name,b.campaign_regex) = 1 and b.rn1 = 1
                 --   left join tmp_hi_rebates_config c on regexp(a.campaign_name,concat('channel-',trim(c.channel_name))) = 1 and c.rn2 = 1
          where stat_time_day = to_date('${date_var}')
          group by ifnull(country_code,''),ifnull(campaign_id,'')) t2
         on t1.country_code = t2.country_code and t1.campaign_id = t2.campaign_id
             full join
         (select
              t.country_code as country_code,
              hi_ad_match.campaign_id  as campaign_id,count(distinct t.user_id ) as new_user_count
          from ods.ods_bs_user t
                   left outer join  ods.ods_bs_ad_match hi_ad_match on hi_ad_match.user_id = t.user_id and hi_ad_match.is_stat_report = 1
          where t.create_time >=
                CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and t.create_time <  CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00')
          group by
              t.country_code,
              hi_ad_match.campaign_id) t3
         on t1.country_code = t3.country_code and t1.campaign_id = t3.campaign_id
             full join
         (select
              hi_user.country_code as country_code,
              hi_ad_match.campaign_id  as campaign_id,
              count(distinct t.user_id) as subscription_refund_count, -- 退订用户数
              count(distinct case when date( CONVERT_TZ(hi_user.create_time,  '+00:00', '+08:00')) = date(t.pay_time) then t.user_id else null end)  as new_user_subscription_refund_count -- 退订新用户数
          from (
                   select  CONVERT_TZ(create_time, '+00:00',  '+08:00') as pay_time, user_id
                   from ods.ods_bs_subscription_user
                   where create_time >= CONVERT_TZ('${date_var}',  '+08:00', '+00:00')  and
                       create_time <  CONVERT_TZ(date_add('${date_var}', INTERVAL 1 DAY),  '+08:00', '+00:00') and  status in (4,5)   and is_test = 2
               ) t
                   left outer join ods.ods_bs_user hi_user on hi_user.user_id = t.user_id
                   left outer join ods.ods_bs_ad_match hi_ad_match on hi_ad_match.user_id = t.user_id and hi_ad_match.is_stat_report = 1
              left anti join ods.ods_bs_white_device hi_white_device
			  on hi_white_device.device_code = hi_user.device_code OR hi_white_device.user_id = hi_user.user_id
          group by
              hi_user.country_code,
              hi_ad_match.campaign_id) t4
         on t1.country_code = t4.country_code and t1.campaign_id = t4.campaign_id
             full join
         (select
              t.country_code as country_code,
              t.campaign_id as campaign_id,
              sum(case when event_type = 1 then 1 else 0 end) as pv,
              sum(case when event_type = 2 then 1 else 0 end) as button_clicks
          from ods.ods_mg_click_ad_lp t
          where to_date(hours_add(t.create_time,8)) = '${date_var}'
          group by
              t.country_code,
              t.campaign_id) t5
         on t1.country_code = t5.country_code and t1.campaign_id = t5.campaign_id) t7
group by campaign_id,dt,country_code