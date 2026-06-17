SET enable_spill = true;
set query_timeout = 600;
insert overwrite dws.dws_user_behavior_1d PARTITION(dt='${date_var}')
select
to_date('${date_var}')    dt ,
a.`user_id` as id               ,
a.`user_name`                   ,
a.`nick_name`                   ,
a.`first_name`                  ,
a.`last_name`                   ,
a.`phone`                       ,
a.`account`                     ,
a.`role`                        ,
a.`coins`                       ,
a.`bonus`                       ,
a.`user_id`                   ,
a.`head_picture_url`            ,
a.`create_by`                   ,
a.`create_time`                 ,
a.`update_by`                   ,
a.`update_time`                 ,
a.`remark`                      ,
a.`tripartite_code`             ,
a.`firebase_source`             ,
a.`bind_time`                   ,
a.`country_name`                ,
a.`region`                      ,
a.`region_name`                 ,
a.`city`                        ,
a.`postal_code`                 ,
a.`lat_lon`                     ,
a.`device_code`                 ,
a.`user_status`                 ,
a.`sex`                         ,
a.`email`                       ,
a.`device_id`                   ,
a.`ip_address`                  ,
a.`country_code`                ,
a.`latest_active_date`          ,
case when a.platform = 1  then 'android'  when   a.platform = 2 then 'ios' else null   end as   platform ,
a.`is_recharge`                 ,
a.`latest_active_ip`            ,
a.`short_play_id`               ,
case when  to_date(CONVERT_TZ(a.create_time,  '+00:00', '+08:00')) = b.dt then 'Y' else null end is_new_user,
b.is_active,
b.is_interactive,
b.is_play_time_real_five_second,
b.is_pay,
if(c.user_id  is not null,'Y',null)    is_ad_match_user,
if(d.device_code is not null  or  d.user_id is not  null,'Y',null)  is_white_device_user
from ods.ods_bs_user a
left join(
    select
        day dt,
        t.uid as user_code,
        max(case when t.event_name IN ('interactive', 'app_launch', 'app_start', 'interactive_by_push', 'active_user')  then 'Y' else null end) as is_active,
        max(case when t.event_name IN ('interactive', 'interactive_by_push', 'active_user')  then 'Y' else null end) as is_interactive,
        max(case when t.event_name in ('play_time_real') and get_json_object(event_extra,'$.seconds') >= 5  then 'Y' else null end) as is_play_time_real_five_second,
        max(case when t.event_name in ('pay_success')    and get_json_object(event_extra, '$.amount') > 0  then 'Y' else null end) as is_pay
    from src.src_app_event_all t
    where t.day = to_date('${date_var}') and t.event_name IN ('interactive', 'app_launch', 'app_start', 'interactive_by_push', 'active_user','play_time_real','pay_success')
    group by
    t.uid,day
) b on a.user_id = b.user_code
left join (
    select user_id
    from  ods.ods_bs_ad_match
    where campaign_id is not null and trim(campaign_id) <> ''
    group by user_id
) c on a.user_id = c.user_id
left join  (
    select user_id, device_code
    from  ods.ods_bs_white_device
    group by user_id,device_code
)  d  on (a.device_code = d.device_code or  a.user_id = d.user_id );

