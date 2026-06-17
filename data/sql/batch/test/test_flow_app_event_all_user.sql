with app_event as (
    select a.day AS dt,
           a.event_id,
           a.event_name,
           a.event_extra,
           cast(from_unixtime(unix_timestamp(a.event_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS event_time,
           a.uid AS user_id,
           CASE (lower(a.system_name)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 ELSE 0 END AS platform,
           a.language AS sys_language,
           a.os_version,
           a.device_id,
           a.app_version,
           a.app_language,
           a.ip_address,
           a.country_code,
           a.model,
           cast(from_unixtime(unix_timestamp(a.server_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS server_time,
           cast(from_unixtime(unix_timestamp(a.localtime, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS localtime,
           cast(from_unixtime(unix_timestamp(a.checktime, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS checktime,
           a.session_id,
           case when '${date_var}'>='2025-07-10' then a.md5_key else
               md5(concat_ws('_',a.dt,a.event_id,a.event_name,a.event_extra,a.event_time,cast(a.uid as string),cast(lower(a.system_name) as string),
                             a.language,a.os_version,a.device_id,a.app_version,a.app_language,a.ip_address,a.country_code,a.model,a.server_time,a.localtime,
                             a.checktime,a.session_id))
               end
               as `sort_field`
    from src.src_app_event_all  a
    where a.dt='${date_var}'
)

insert overwrite table test.test_flow_app_event_all_user partition(dt='${date_var}')
select
    a.`event_id`,a.`event_name`,a.`event_extra`,a.`event_time`,a.`user_id`,a.`platform`,a.`sys_language`,a.`os_version`,
    a.`device_id`,a.`app_version`,a.`app_language`,a.`ip_address`,a.`country_code`,a.`model`,a.`server_time`,a.`localtime`,
    a.`checktime`,a.`session_id`,a.`sort_field`,b.create_time as u_create_time,b.device_id as u_device_id,
    b.country_code as u_country_code,b.platform as u_platform,b.short_play_id as u_short_play_id
from app_event a
         left join dim.dim_user_account_view b on a.user_id=b.user_id;