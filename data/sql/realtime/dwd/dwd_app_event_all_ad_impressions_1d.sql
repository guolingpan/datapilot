SET enable_spill = true;
insert overwrite dwd.dwd_app_event_all_ad_impressions_1d PARTITION(dt='${date_var}')
select
a.`day` as dt                                    ,
a.`event_id`                                            ,
a.`event_name`                                          ,
a.`event_extra`                                         ,
a.`event_time`                                          ,
a.`uid`                                                 ,
lower(a.`system_name`) platform                                         ,
a.`language`                                            ,
a.`os_version`                                          ,
a.`device_id`                                           ,
a.`app_version`                                         ,
a.`app_language`                                        ,
a.`ip_address`                                          ,
a.`country_code`                                        ,
a.`model`                                               ,
a.`server_time`                                         ,
a.`localtime`                                           ,
a.`checktime`                                           ,
a.`session_id`                                          ,
-- ods_bs_user
b.user_id                            ,
b.`user_name`                                           ,
b.`nick_name`                                           ,
b.`first_name`                                          ,
b.`last_name`                                           ,
b.`phone`                                               ,
b.`account`                                             ,
b.`role`                                                ,
b.`coins`                                               ,
b.`bonus`                                               ,
b.`user_id`                                           ,
b.`head_picture_url`                                    ,
b.`create_by`                                           ,
b.`create_time`                                         ,
b.`update_by`                                           ,
b.`update_time`                                         ,
b.`remark`                                              ,
b.`tripartite_code`                                     ,
b.`firebase_source`                                     ,
b.`bind_time`                                           ,
b.`country_code`   as user_country_code                 ,
b.`country_name`                                        ,
b.`region`                                              ,
b.`region_name`                                         ,
b.`city`                                                ,
b.`postal_code`                                         ,
b.`lat_lon`                                             ,
b.`device_code`                                         ,
b.`user_status`                                         ,
b.`sex`                                                 ,
b.`email`                                               ,
b.`latest_active_date`                                  ,
 case when b.platform = 1  then 'android'  when   b.platform = 2 then 'ios' else null   end as   user_platform ,
b.`is_recharge`                                         ,
b.`latest_active_ip`                                    ,
b.`short_play_id`
from
(
  select
  *
  from  src.src_app_event_all
  where day = to_date('${date_var}') and event_name =  'ad_impressions'
) a
left join ods.ods_bs_user b on a.uid = b.user_id;