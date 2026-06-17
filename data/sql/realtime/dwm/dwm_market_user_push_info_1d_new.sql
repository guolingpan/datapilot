/*

CREATE TABLE dwm.`dwm_market_user_push_info_1d_new` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` int(11) NULL COMMENT "手机系统（androidios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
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
  `push_send_cnt` bigint(20) NULL COMMENT "push_send事件数",
  `push_open_cnt` bigint(20) NULL COMMENT "push_open事件数",
  `fst_tm` datetime NULL COMMENT "推送首次展示时间",
  `lst_tm` datetime NULL COMMENT "推送末次展示时间",
  `etl_tm` datetime NULL COMMENT ""
) ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "推送事件表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 5



*/


set query_timeout = 900;
SET enable_spill = true;



insert overwrite dwm.`dwm_market_user_push_info_1d_new`  partition(dt='2025-10-27')  -- 表达式分区建表才支持 这种写法---

with order_info as (
      select    a.dt,
                a.user_id,
                a.event_name,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version
                -- get_json_object(a.event_extra,'$.push_id')          as  push_id,
                -- get_json_object(a.event_extra,'$.title')              as  title,
                -- get_json_object(a.event_extra,'$.content')            as  content,
                -- get_json_object(a.event_extra,'$.reel_id')            as  short_play_code
            ,count(*) push_cnt
            ,min(a.server_time) fst_watch_tm
            ,max(a.server_time) lst_watch_tm
      from (

        select a.dt,
            a.platform,
            a.event_name,
            a.user_id,
            a.event_id,
            a.os_version,
            a.sys_language,
            a.country_code,
            a.app_language,
            a.app_version,
            a.event_extra,
            a.server_time --  数据上报时间
      from dwd.dwd_flow_app_event_all_view  a
      where a.dt='2025-10-27'
      and (a.event_name in  ('push_send','push_open') and a.platform = 1 or a.event_name in  ('push_open') and a.platform = 2)
      -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
      -- qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
      ) a
      group by 1,2,3,4,5,6,7,8,9
)


,ios_push_send as (
  select    a.dt
            ,a.user_id
            ,a.event_name
            ,2  platform

            ,null os_version
            ,null sys_language
            ,null app_language
            ,null country_code
            ,null app_version
            -- ,get_json_object(a.event_extra,'$.push_id')            as  push_id
            -- ,get_json_object(a.event_extra,'$.title')              as  title
            -- ,get_json_object(a.event_extra,'$.content')            as  content
            -- ,get_json_object(a.event_extra,'$.reel_id')            as  short_play_code
            ,count(*) push_cnt
            ,min(a.create_time) fst_watch_tm
            ,max(a.create_time) lst_watch_tm
  from dwd.dwd_flow_bs_event_record_view  a
  where a.dt='2025-10-27'
  group by 1,2,3,4,5,6,7,8,9
)












select
 a.dt,
 a.user_id,
 md5(concat_ws('-',
   a.user_id,a.platform,a.os_version,a.sys_language,ifnull(a.country_code,b.country_code),a.app_language,a.app_version --,a.`push_id`,a.title,a.content,a.short_play_code
)) as md5_key,
 a.platform, a.os_version, a.sys_language, a.app_language, ifnull(a.country_code,b.country_code) country_code, a.app_version
-- ,a.push_id
-- ,a.title
-- ,a.content
-- ,a.short_play_code
,b.create_time reg_tm
,datediff(a.dt,b.create_time) as reg_days
,b.device_id as reg_device_id
,b.country_code as reg_country_code
,b.platform as reg_platform
,b.short_play_id as fst_unlock_sp_id
,sum(if(event_name = 'push_send',push_cnt,0))  push_send_cnt
,sum(if(event_name = 'push_open',push_cnt,0))  push_open_cnt
,min(fst_watch_tm) as fst_watch_tm  --  当天首次推送时间
,max(lst_watch_tm) as lst_watch_tm   -- 当天末次推送时间
,now() as etl_tm
from (
  select * from order_info
  union all
  select * from ios_push_send
  ) a
inner join dim.dim_user_account_view b on a.user_id=b.user_id
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
 ;
