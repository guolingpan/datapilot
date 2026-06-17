insert overwrite table dwm.dwm_watch_user_play_time_real_1d partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
with play_time_real as (-- 要先去重
select dt, platform, user_id, event_id, os_version, sys_language, country_code, app_language, app_version, server_time,
       u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
       get_json_object(event_extra,'$.reel_id') as short_play_code,
       get_json_object(event_extra,'$.episode') as episode,
       round(get_json_object(event_extra,'$.seconds')) as seconds,
       get_json_object(event_extra,'$.scene') as scene,
       --  新增字段
	      get_json_object(event_extra,'$.from') as page_from,
          get_json_object(event_extra,'$.resource_bit_id') as resource_bit_id,
          get_json_object(event_extra,'$.module_name') as module_name,
          get_json_object(event_extra,'$.module_id') as module_id,
          get_json_object(event_extra,'$.h5_link_id') as h5_link_id,
          get_json_object(event_extra,'$.lock_begin') as lock_begin,
          get_json_object(event_extra,'$.level') as level_num,
          get_json_object(event_extra,'$.level_type') as level_type

from(
   select dt,platform,user_id,event_id,os_version,sys_language,country_code,app_language,app_version,event_extra,server_time, --  数据上报时间
           u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
           row_number() over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,a.sort_field) rn
    from dwd.dwd_flow_app_event_all_user  a
    where a.dt='${date_var}' and a.event_name in ('play_time_real') and a.u_device_id is not null
    ) t1
    where rn=1
)
select a.user_id,
       a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
       cast(a.short_play_code as int) as short_play_code,
       cast(a.episode as int) as episode,
       a.scene,
	   page_from,
       resource_bit_id,
       module_name,
       module_id,
       h5_link_id,
       lock_begin,
       level_num,
       level_type,

           a.u_create_time as reg_tm,
           datediff(a.dt,a.u_create_time) as reg_days,
           a.u_device_id as reg_device_id,
           a.u_country_code as reg_country_code,
           a.u_platform as reg_platform,
           a.u_short_play_id as fst_unlock_sp_id,

       count(1) as  watch_cnt,-- 观看次数
       sum(seconds) watch_times, -- 总观看时长
       max(seconds) max_seconds,  -- 最长的一次观看时长
       min(if(seconds > 0,seconds,null)) min_seconds,  -- 最短的一次观看时长
       count(if(seconds>=5,1,null)) as eff_watch_cnt ,-- 有效观看次数
       sum(if(seconds>=5,seconds,0)) eff_watch_times, -- 有效观看时长
       min(server_time) as fst_watch_tm , --  当天首次观看时间
       max(server_time) as lst_watch_tm,   -- 当天末次观看时间
       current_timestamp() as etl_tm
from play_time_real a
-- inner join dim.dim_user_account_view b on a.user_id=b.user_id
where short_play_code >0  -- 过滤掉没有剧code的数据-------------
       and seconds>0
	   
 and ((dt='${date_var}' and dt<='2026-02-02') or (dt='${date_var}' and dt>'2026-02-02' and  seconds<=3600*24))
 
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24;





/*

CREATE TABLE dwm.dwm_watch_user_play_time_real_1d_new(
	  `user_id` bigint COMMENT '用户id', 
	  `platform` int COMMENT '手机系统（1:android,2:ios)', 
	  `os_version` varchar(65533) COMMENT '手机具体的系统版本例如 ios17,ios18等', 
	  `sys_language` varchar(65533) COMMENT '系统语言', 
	  `app_language` varchar(65533) COMMENT '界面语言', 
	  `country_code` varchar(65533) COMMENT '国家代码', 
	  `app_version` varchar(65533) COMMENT 'app版本号', 
	  `short_play_code` int COMMENT '剧code,传剧关联的id', 
	  `episode` int COMMENT '剧集（表示第几集）,传入当前剧集数', 
	  `scene` varchar(65533) COMMENT '播放场景', 
	  `page_from` varchar(65533) COMMENT '来源', 
	  `resource_bit_id` varchar(65533) COMMENT '资源位Id', 
	  `module_name` varchar(65533) COMMENT '模块名称', 
	  `module_id` varchar(65533) COMMENT '模块Id', 
	  `h5_link_id` varchar(65533) COMMENT '上报H5生成链接的链接id', 
	  `lock_begin` varchar(65533) COMMENT '解锁', 
	  `level_num` varchar(65533) COMMENT '实验组', 
	  `level_type` varchar(65533) COMMENT '实验类型', 
	  `reg_tm` string COMMENT '注册日期（年月日-时分秒)', 
	  `reg_days` int COMMENT '广告解锁留存天数（针对注册的日期）可以用来判断是否是新老用户', 
	  `reg_device_id` varchar(65533) COMMENT '设备id', 
	  `reg_country_code` varchar(65533) COMMENT '国家编码', 
	  `reg_platform` int COMMENT '平台 1-安卓 2-ios', 
	  `fst_unlock_sp_id` bigint COMMENT '首次解锁剧id', 
	  `watch_cnt` bigint COMMENT '观看次数', 
	  `watch_times` bigint COMMENT '观看时长', 
	  `max_watch_times` bigint COMMENT '最长的一次观看时长', 
	  `min_watch_times` bigint COMMENT '最短的一次观看时长', 
	  `eff_watch_cnt` bigint COMMENT '有效观看次数', 
	  `eff_watch_times` bigint COMMENT '有效观看时长', 
	  `fst_tm` string COMMENT '当天首次观看时间', 
	  `lst_tm` string COMMENT '当天末次观看时间', 
	  `etl_tm` string COMMENT '清洗时间')

COMMENT '用户观看剧集play_time_real 轻度汇总表'
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet

*/