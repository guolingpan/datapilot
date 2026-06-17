/**
CREATE TABLE dwm.dwm_watch_user_enter_reel_play_1d (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` varchar(65533) NULL COMMENT "手机系统",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version`  varchar(65533) NULL COMMENT "app版本号",
  `page_from`  varchar(65533) NULL COMMENT "前向来源",
  `short_play_code`  bigint NULL COMMENT "短剧code",
  `first_drama`  varchar(65533) NULL COMMENT "是否首个播放剧",
  `module_id`  varchar(65533) NULL COMMENT "首页各模块名称",
  `module_name`  varchar(65533) NULL COMMENT "首页各模块的位置id",
  `module_type`  varchar(65533) NULL COMMENT "模块类型",
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` bigint(20) NULL COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533) NULL COMMENT "设备id",
  `reg_country_code` varchar(65533) NULL COMMENT "国家编码",
  `reg_platform` int(11) NULL COMMENT "平台 1-安卓 2-ios",
  `fst_unlock_sp_id` bigint(20) NULL COMMENT "首次解锁剧id",
  `enter_cnt` bigint(20) NULL COMMENT "进入播放次数",
  `fst_tm` datetime NULL COMMENT "当天首次展示时间",
  `lst_tm` datetime NULL COMMENT "当天末次展示时间",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "enter_reel_play进入播放页_轻度汇总表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `user_id`) BUCKETS 3
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);

 */

insert overwrite dwm.dwm_watch_user_enter_reel_play_1d partition (dt='${date_var}')
with a as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,
               row_number() over(partition by dt,event_id,event_name order by server_time desc) rn
        from dwd.dwd_flow_app_event_all_view
        where dt='${date_var}'and event_name in('enter_reel_play')
            and user_id is not null
    ) a1
    where rn=1
)
select dt,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,page_from,
       short_play_code,first_drama,module_id,module_name,module_type,reg_tm,reg_days,reg_device_id,reg_country_code,
           reg_platform,fst_unlock_sp_id)) as md5_key,
       platform,
       os_version,
       sys_language,
       app_language,
       country_code,
       app_version,
       page_from,
       short_play_code,
       first_drama,
       module_id,
       module_name,
       module_type,
       reg_tm,
       reg_days,
       reg_device_id,
       reg_country_code,
       reg_platform,
       fst_unlock_sp_id,
       enter_cnt,
       fst_tm,
       lst_tm,
       now() as etl_tm
from(
    select a.dt,a.user_id,a.platform,a.os_version,a.sys_language,a.app_language,
           a.country_code,a.app_version,
           get_json_object(a.event_extra,'$.from') as page_from,
           get_json_object(a.event_extra,'$.reel_id') as short_play_code,
           get_json_object(a.event_extra,'$.first_drama') as first_drama,
           get_json_object(a.event_extra,'$.module_id') as module_id,
           get_json_object(a.event_extra,'$.module_name') as module_name,
           get_json_object(a.event_extra,'$.module_type') as module_type,
           b.create_time as reg_tm,
           datediff(a.dt,b.create_time) as reg_days,
           b.device_id as reg_device_id,
           b.country_code as reg_country_code,
           b.platform as reg_platform,
           b.short_play_id as fst_unlock_sp_id,
           count(1) as  enter_cnt,-- 展示次数
           min(server_time) as fst_tm , --  当天首次展示时间
           max(server_time) as lst_tm   -- 当天末次展示时间
    from a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20
)t1;