

--  新脚本 --- 
CREATE VIEW dwd.`dwd_flow_app_event_all_view` AS 
 select `t1`.`dt`,`t1`.`event_id`,`t1`.`event_name`,`t1`.`event_extra`,`t1`.`event_time`,`t1`.`user_id`,`t1`.`platform`,`t1`.`sys_language`,`t1`.`os_version`,`t1`.`device_id`,`t1`.`app_version`,`t1`.`app_language`,
	       `t1`.`ip_address`,`t1`.`country_code`,`t1`.`model`,`t1`.`server_time`,`t1`.`localtime`,`t1`.`checktime`,`t1`.`session_id`,
	       md5(concat_ws('_',`t1`.`dt`,`t1`.`event_id`,`t1`.`event_name`,`t1`.`event_extra`,`t1`.`event_time`,cast(`t1`.`user_id` as string),cast(`t1`.`platform` as string),
	            `t1`.`sys_language`,`t1`.`os_version`,`t1`.`device_id`,`t1`.`app_version`,`t1`.`app_language`,`t1`.`ip_address`,`t1`.`country_code`,`t1`.`model`,`t1`.`server_time`,`t1`.`localtime`,
	            `t1`.`checktime`,`t1`.`session_id`)) as `sort_field`
	from(
	    SELECT
	      `src_app_event_all`.`day` AS `dt`,
	      `src_app_event_all`.`event_id`,
	      `src_app_event_all`.`event_name`,
	      `src_app_event_all`.`event_extra`,
	    cast(from_unixtime(unix_timestamp(`src_app_event_all`.`event_time`, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS `event_time`,
	      `src_app_event_all`.`uid` AS `user_id`,
	      CASE (lower(`src_app_event_all`.`system_name`)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 ELSE 0 END AS `platform`,
	      `src_app_event_all`.`language` AS `sys_language`,
	      `src_app_event_all`.`os_version`,
	      `src_app_event_all`.`device_id`,
	      `src_app_event_all`.`app_version`,
	      `src_app_event_all`.`app_language`,
	      `src_app_event_all`.`ip_address`,
	      `src_app_event_all`.`country_code`,
	      `src_app_event_all`.`model`,
	    cast(from_unixtime(unix_timestamp(`src_app_event_all`.`server_time`, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS `server_time`,
	    cast(from_unixtime(unix_timestamp(`src_app_event_all`.`localtime`, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS `localtime`,
	    cast(from_unixtime(unix_timestamp(`src_app_event_all`.`checktime`, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS `checktime`,
	      `src_app_event_all`.`session_id`
	    from `src`.`src_app_event_all`
	    where `src_app_event_all`.`dt`<'2025-07-10'
	)`t1`
	union all
	select `t1`.`dt`,`t1`.`event_id`,`t1`.`event_name`,`t1`.`event_extra`,`t1`.`event_time`,`t1`.`user_id`,`t1`.`platform`,`t1`.`sys_language`,`t1`.`os_version`,`t1`.`device_id`,`t1`.`app_version`,`t1`.`app_language`,
	       `t1`.`ip_address`,`t1`.`country_code`,`t1`.`model`,`t1`.`server_time`,`t1`.`localtime`,`t1`.`checktime`,`t1`.`session_id`,
	       `t1`.`md5_key` as `sort_field`
	from(
	    SELECT
	      `src_app_event_all`.`day` AS `dt`,
	      `src_app_event_all`.`event_id`,
	      `src_app_event_all`.`event_name`,
	      `src_app_event_all`.`event_extra`,
	    cast(from_unixtime(unix_timestamp(`src_app_event_all`.`event_time`, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS `event_time`,
	      `src_app_event_all`.`uid` AS `user_id`,
	      CASE (lower(`src_app_event_all`.`system_name`)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 ELSE 0 END AS `platform`,
	      `src_app_event_all`.`language` AS `sys_language`,
	      `src_app_event_all`.`os_version`,
	      `src_app_event_all`.`device_id`,
	      `src_app_event_all`.`app_version`,
	      `src_app_event_all`.`app_language`,
	      `src_app_event_all`.`ip_address`,
	      `src_app_event_all`.`country_code`,
	      `src_app_event_all`.`model`,
	    cast(from_unixtime(unix_timestamp(`src_app_event_all`.`server_time`, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS `server_time`,
	    cast(from_unixtime(unix_timestamp(`src_app_event_all`.`localtime`, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS `localtime`,
	    cast(from_unixtime(unix_timestamp(`src_app_event_all`.`checktime`, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS `checktime`,
	      `src_app_event_all`.`session_id`,
	    `src_app_event_all`.`md5_key`
	    from `src`.`src_app_event_all`
	    where `src_app_event_all`.`dt`>='2025-07-10'
)`t1`  








--   原始脚本--



CREATE or replace VIEW dwd.`dwd_flow_app_event_all_view_new` (
  `dt` COMMENT "日期 day utc8",
  `event_id` COMMENT "事件id",
  `event_name` COMMENT "事件名称",
  `event_extra` COMMENT "扩展属性",
  `event_time` COMMENT "客户端事件时间,utc8",
  `user_id` COMMENT "用户 uid",
  `platform` COMMENT "系统名称,android,ios",
  `sys_language` COMMENT "手机语言",
  `os_version` COMMENT "操作系统版本",
  `device_id` COMMENT "设备id",
  `app_version` COMMENT "app版本",
  `app_language` COMMENT "app语言",
  `ip_address` COMMENT "ip地址",
  `country_code` COMMENT "国家",
  `model` COMMENT "model机型",
  `server_time` COMMENT "服务器接收时间 ,utc8",
  `local_time` COMMENT "localtime,utc8",
  `check_time` COMMENT "checktime,utc8",
  `session_id` COMMENT "会话id",
    sort_field comment '用于排序去重'
) AS
select dt,event_id,event_name,event_extra,event_time,user_id,platform,sys_language,os_version,device_id,app_version,app_language,
       ip_address,country_code,model,server_time,localtime,checktime,session_id,
       md5(concat_ws('_',dt,event_id,event_name,event_extra,event_time,cast(user_id as string),cast(platform as string),
            sys_language,os_version,device_id,app_version,app_language,ip_address,country_code,model,server_time,localtime,
            checktime,session_id)) as sort_field
from(
    SELECT
      `day` AS `dt`,
      `event_id`,
      `event_name`,
      `event_extra`,
    cast(from_unixtime(unix_timestamp(event_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS event_time,
      `uid` AS `user_id`,
      CASE (lower(`system_name`)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 ELSE 0 END AS `platform`,
      `language` AS `sys_language`,
      `os_version`,
      `device_id`,
      `app_version`,
      `app_language`,
      `ip_address`,
      `country_code`,
      `model`,
    cast(from_unixtime(unix_timestamp(server_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS server_time,
    cast(from_unixtime(unix_timestamp(localtime, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS localtime,
    cast(from_unixtime(unix_timestamp(checktime, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS checktime,
      `session_id`
    from src.src_app_event_all
    where dt<'2025-07-10'
)t1
union all
select dt,event_id,event_name,event_extra,event_time,user_id,platform,sys_language,os_version,device_id,app_version,app_language,
       ip_address,country_code,model,server_time,localtime,checktime,session_id,
       md5_key as sort_field
from(
    SELECT
      `day` AS `dt`,
      `event_id`,
      `event_name`,
      `event_extra`,
    cast(from_unixtime(unix_timestamp(event_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS event_time,
      `uid` AS `user_id`,
      CASE (lower(`system_name`)) WHEN 'android' THEN 1 WHEN 'ios' THEN 2 ELSE 0 END AS `platform`,
      `language` AS `sys_language`,
      `os_version`,
      `device_id`,
      `app_version`,
      `app_language`,
      `ip_address`,
      `country_code`,
      `model`,
    cast(from_unixtime(unix_timestamp(server_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS server_time,
    cast(from_unixtime(unix_timestamp(localtime, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS localtime,
    cast(from_unixtime(unix_timestamp(checktime, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) AS checktime,
      `session_id`,
    md5_key
    from src.src_app_event_all
    where dt>='2025-07-10'
)t1;