/*

CREATE TABLE dwm.`dwm_market_ios_user_push_send_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` int(11) NULL COMMENT "手机系统（ios)",
  `country_code` varchar(20) NULL COMMENT "国家编码",
  `push_id` varchar(65533) NULL COMMENT "Push的id",
  `title` varchar(65533) NULL COMMENT "标题",
  `content` varchar(65533) NULL COMMENT "内容",
  `short_play_code` bigint(20) NULL COMMENT "剧id",
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` bigint(20) NULL COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533) NULL COMMENT "设备id",
  `reg_country_code` varchar(65533) NULL COMMENT "国家编码",
  `reg_platform` int(11) NULL COMMENT "平台 1-安卓 2-ios",
  `fst_unlock_sp_id` bigint(20) NULL COMMENT "首次解锁剧id",
  `push_send_cnt` bigint(20) NOT NULL COMMENT "push_send事件数",
  `fst_tm` datetime NULL COMMENT "推送首次展示时间",
  `lst_tm` datetime NULL COMMENT "推送末次展示时间",
  `etl_tm` datetime NULL COMMENT ""
) ENGINE=OLAP
DUPLICATE KEY(`dt`, `user_id`, `md5_key`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 4




*/


set query_timeout = 900;
SET enable_spill = true;



insert overwrite dwm.`dwm_market_ios_user_push_send_1d`  partition(dt='2025-10-27')  -- 表达式分区建表才支持 这种写法---
with order_info as (
      select    a.dt,
                a.user_id,
                2  platform,
                a.event_name,
                a.create_time,
                get_json_object(a.event_extra,'$.content')            as  content,
                get_json_object(a.event_extra,'$.level')              as  level_num,
                get_json_object(a.event_extra,'$.push_id')            as  push_id,
                get_json_object(a.event_extra,'$.reel_id')            as  short_play_code,
                get_json_object(a.event_extra,'$.title')              as  title,
                get_json_object(a.event_extra,'$.type')               as  `type`
      from dwd.dwd_flow_bs_event_record_view  a
      where a.dt='2025-10-27'
)

select
 a.dt,
 a.user_id,
 md5(concat_ws('-',
   a.user_id,a.platform,b.country_code
--    ,c.os_version,c.sys_language,c.app_language,c.country_code,c.app_version
,a.push_id
,a.title
,a.content
,a.short_play_code
)) as md5_key
,a.platform
,b.country_code
-- ,c.os_version,c.sys_language,c.app_language,c.country_code,c.app_version
,a.push_id
,a.title
,a.content
,a.short_play_code
,b.create_time reg_tm
,datediff(a.dt,b.create_time) as reg_days
,b.device_id as reg_device_id
,b.country_code as reg_country_code
,b.platform as reg_platform
,b.short_play_id as fst_unlock_sp_id
,count(*)  push_send_cnt
,min(a.create_time) as fst_watch_tm  --  当天首次推送时间
,max(a.create_time) as lst_watch_tm   -- 当天末次推送时间
,now() as etl_tm
from order_info a
inner join dim.dim_user_account_view b on a.user_id=b.user_id
-- left join (
--   select
--     user_id,
--     any_value(os_version)   os_version,
--     any_value(sys_language) sys_language,
--     any_value(app_language) app_language,
--     any_value(country_code) country_code,
--     any_value(app_version)  app_version
--   from dwm.`dwm_user_wide_active_1d`
--   where dt='2025-10-27'
--   group by 1
-- ) c on a.user_id = b.user_id
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15 --,15,16,17,18,19
 ;
