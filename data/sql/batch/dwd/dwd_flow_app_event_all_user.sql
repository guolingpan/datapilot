/*CREATE TABLE dwd.dwd_flow_app_event_all_user(
    `event_id` string COMMENT '事件id',
    `event_name` string comment '事件名称',
    `event_extra` string COMMENT '扩展属性',
    `event_time` string COMMENT '客户端事件时间，yyyy-MM-dd HH:mm:ss',
    `user_id` bigint COMMENT '用户user_code，对应现在的bs_user表的user_id字段',
    `platform` int COMMENT '系统名称',
    `sys_language` string COMMENT '语言',
    `os_version` string COMMENT '操作系统版本',
    `device_id` string COMMENT '设备id',
    `app_version` string COMMENT 'app版本',
    `app_language` string COMMENT 'app语言',
    `ip_address` string COMMENT 'ip地址',
    `country_code` string COMMENT '国家',
    `model` string COMMENT 'model',
    `server_time` string COMMENT '服务器接收时间，yyyy-MM-dd HH:mm:ss',
    `localtime` string COMMENT 'localtime',
    `checktime` string COMMENT 'checktime',
    `session_id` string COMMENT 'session_id',
    `sort_field` string COMMENT '排序字段',
    u_create_time string comment '用户create_time',
    u_device_id  string comment '用户device_id',
    u_country_code string comment '用户country_code',
    u_platform int comment '用户platform',
    u_short_play_id bigint comment '用户short_play_id')
    PARTITIONED BY (
  `dt` string
  )
ROW FORMAT SERDE
  'org.apache.hadoop.hive.ql.io.orc.OrcSerde'
STORED AS INPUTFORMAT
  'org.apache.hadoop.hive.ql.io.orc.OrcInputFormat'
OUTPUTFORMAT
  'org.apache.hadoop.hive.ql.io.orc.OrcOutputFormat'
TBLPROPERTIES (
  'bucketing_version'='2',
  'last_modified_by'='root',
  'last_modified_time'='1731310592',
  'orc.compress'='ZLIB',
  'transient_lastDdlTime'='1755741675')*/

with app_event as (
--     select a.dt,a.`event_id`,a.`event_name`,a.`event_extra`,a.`event_time`,a.`user_id`,a.`platform`,a.`sys_language`,a.`os_version`,
--     a.`device_id`,a.`app_version`,a.`app_language`,a.`ip_address`,a.`country_code`,a.`model`,a.`server_time`,a.`localtime`,
--     a.`checktime`,a.`session_id`,a.`sort_field`
--     from dwd.dwd_flow_app_event_all_view  a
--     where a.dt='${date_var}'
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

insert overwrite table dwd.dwd_flow_app_event_all_user partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
select
    a.`event_id`,a.`event_name`,a.`event_extra`,a.`event_time`,a.`user_id`,a.`platform`,a.`sys_language`,a.`os_version`,
    a.`device_id`,a.`app_version`,a.`app_language`,a.`ip_address`,a.`country_code`,a.`model`,a.`server_time`,a.`localtime`,
    a.`checktime`,a.`session_id`,a.`sort_field`,b.create_time as u_create_time,b.device_id as u_device_id,
    b.country_code as u_country_code,b.platform as u_platform,b.short_play_id as u_short_play_id
from app_event a
-- inner join dim.dim_user_account_view b on a.user_id=b.user_id;
left join dim.dim_user_account_view b on a.user_id=b.user_id;