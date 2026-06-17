



with task_finish_reward_fail as (-- 要先去重
   select a.dt,
       a.platform,
       a.user_id,
       a.event_id,
       a.os_version,
       a.sys_language,
       a.country_code,
       a.app_language,
       a.app_version,
       a.event_extra,
       u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
        row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field ) as rk_desc,
       a.server_time --  数据上报时间
 from dwd.dwd_flow_app_event_all_user  a
where a.dt='${date_var}' and a.u_device_id is not null
and a.event_name in ('task_finish_reward_fail')
 -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
)

insert overwrite table  dwm.`dwm_inter_user_task_finish_reward_fail_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
select
           a.user_id,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,

           get_json_object(event_extra,'$.from')  as `page_from`,
           get_json_object(event_extra,'$.scene')  as `scene`,

           get_json_object(event_extra,'$.level')  as `level_num`,
           get_json_object(event_extra,'$.level_type')  as `level_type`,


           get_json_object(event_extra,'$.completion_progress')   as `completion_progress`,
           get_json_object(event_extra,'$.type')   as `type`,
           get_json_object(event_extra,'$.task_name')   as `task_name`,
          get_json_object(event_extra,'$.task_id')   as `task_id`,
           a.u_create_time as reg_tm,
           datediff(a.dt,date(a.u_create_time)) as reg_days,
           a.u_device_id as reg_device_id,
           a.u_country_code as reg_country_code,
           a.u_platform as reg_platform,
           a.u_short_play_id as fst_unlock_sp_id,
           count(1) as  reward_fail_cnt,-- 展示次数

           sum(get_json_object(event_extra,'$.bonus'))  bonus,

           min(server_time) as fst_watch_tm , --  当天首次展示时间
           max(server_time) as lst_watch_tm ,  -- 当天末次展示时间
           now() as etl_tm
    from task_finish_reward_fail a
 where   rk_desc=1
 group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21
  ;



/*

CREATE TABLE dwm.`dwm_inter_user_task_finish_reward_fail_1d` (
  `user_id` bigint   COMMENT "用户id",
  `platform` varchar(65533)  COMMENT "手机系统（androidios)",
  `os_version` varchar(65533)  COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533)  COMMENT "系统语言",
  `app_language` varchar(65533)  COMMENT "界面语言",
  `country_code` varchar(65533)  COMMENT "国家代码",
  `app_version` varchar(65533)  COMMENT "app版本号",

  `page_from` varchar(65533)  COMMENT "from",
  `scene` varchar(65533)  COMMENT "scene",

  `level_num` varchar(65533)  COMMENT "实验分组",
  `level_type` varchar(65533)  COMMENT "实验名",

  `completion_progress` varchar(65533)  COMMENT "累计看剧任务完成任意一个节点时上报使用子任务的节点字段（1.2.5）",
  `type` varchar(65533)  COMMENT "新手任务：newbie_task 每日任务:daily_task 累计看剧任务：watch_drama（1.2.5）",
  `task_name` varchar(65533)  COMMENT "任务名称",
  task_id  varchar(65533)  COMMENT "任务Id",

  `reg_tm` string  COMMENT "注册日期（年月日-时分秒)",
  `reg_days` int  COMMENT "广告解锁留存天数（针对注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533)  COMMENT "设备id",
  `reg_country_code` varchar(65533)  COMMENT "注册国家",
  `reg_platform` int  COMMENT "注册平台 1：android 2：ios 0:other",
  `fst_unlock_sp_id` int  COMMENT "首次解锁剧id",
  `reward_fail_cnt` int  COMMENT "领取任务奖励失败次数",
  `bonus_ant` int  COMMENT "获得奖励数量",
  `fst_tm` string  COMMENT "当天首次展示时间",
  `lst_tm` string  COMMENT "当天末次展示时间",
  `etl_tm` string  COMMENT "清洗时间"
) comment '任务中心-领取任务奖励失败 task_finish_reward_fail轻度汇总表'
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet


 */