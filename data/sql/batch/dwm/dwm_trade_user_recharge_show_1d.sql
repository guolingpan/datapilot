

with a as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version,u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,
               u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
               row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field) rn
        from dwd.dwd_flow_app_event_all_user
        where dt='${date_var}' and u_device_id is not null and event_name in ('recharge_show','recharge_show_end') and user_id is not null
    ) a1
    where rn=1
)


insert overwrite table dwm.dwm_trade_user_recharge_show_1d partition (dt='${date_var}')
select user_id,
       event_name,
       platform,
       os_version,
       sys_language,
       app_language,
       country_code,
       app_version,
       scene,
       level_type,
       level_num,
       cast(short_play_code as bigint) as short_play_code,
       cast(episode as bigint) as episode,
       action,
       cast(lock_begin as bigint) as lock_begin,
	   cast(monetization_id as int) as monetization_id,
	   cast(audience_id as int) as audience_id,
       reg_tm,
       reg_days,
       reg_device_id,
       reg_country_code,
       reg_platform,
       fst_unlock_sp_id,
       recharge_show_cnt,
       fst_tm,
       lst_tm,
       current_timestamp() as etl_tm
from(
    select a.dt,a.user_id,a.event_name,a.platform,a.os_version,a.sys_language,a.app_language,
           a.country_code,a.app_version,
           get_json_object(event_extra,'$.scene') as scene,
           get_json_object(event_extra,'$.level_type') as level_type,
           get_json_object(event_extra,'$.level') as level_num,
           get_json_object(event_extra,'$.reel_id') as short_play_code,
           get_json_object(event_extra,'$.episode') as episode,
           get_json_object(event_extra,'$.action') as action,
           get_json_object(event_extra,'$.lock_begin') as lock_begin,
		   get_json_object(event_extra,'$.monetization_id') as monetization_id,
		   get_json_object(event_extra,'$.audience_id') as audience_id,
           a.u_create_time as reg_tm,
           datediff(a.dt,a.u_create_time) as reg_days,
           a.u_device_id as reg_device_id,
           a.u_country_code as reg_country_code,
           a.u_platform as reg_platform,
           a.u_short_play_id as fst_unlock_sp_id,
           count(1) as  recharge_show_cnt,-- 展示次数
           min(server_time) as fst_tm , --  当天首次展示时间
           max(server_time) as lst_tm   -- 当天末次展示时间
    from a
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24
)t1;







/*

CREATE TABLE dwm.dwm_trade_user_recharge_show_1d_new(
 	  `user_id` bigint COMMENT '用户id', 
	   `event_name` varchar(65533) COMMENT '事件名称', 
	  `platform` varchar(65533) COMMENT '手机系统', 
	  `os_version` varchar(65533) COMMENT '手机具体的系统版本例如 ios17,ios18等', 
	  `sys_language` varchar(65533) COMMENT '系统语言', 
	  `app_language` varchar(65533) COMMENT '界面语言', 
	  `country_code` varchar(65533) COMMENT '国家代码', 
	  `app_version` varchar(65533) COMMENT 'app版本号', 
	  `scene` varchar(65533) COMMENT '场景', 
	  `level_type` varchar(65533) COMMENT '实验名', 
	  `level_num` varchar(65533) COMMENT '实验分组', 
	  `short_play_code` bigint COMMENT '剧code', 
	  `episode` bigint COMMENT '剧集（表示第几集）', 
	  `action` varchar(65533) COMMENT '触发动作', 
	  `lock_begin` int COMMENT '解锁卡点', 
	  monetization_id int comment '策略id',
	  audience_id int comment '受众id',
	  `reg_tm` string COMMENT '注册日期（年月日-时分秒)', 
	  `reg_days` bigint COMMENT '(事件时间-注册的日期）可以用来判断是否是新老用户', 
	  `reg_device_id` varchar(65533) COMMENT '设备id', 
	  `reg_country_code` varchar(65533) COMMENT '国家编码', 
	  `reg_platform` int COMMENT '平台 1-安卓 2-ios', 
	  `fst_unlock_sp_id` bigint COMMENT '首次解锁剧id', 
	  `recharge_show_cnt` bigint COMMENT '展示次数', 
	  `fst_tm` string COMMENT '当天首次展示时间', 
	  `lst_tm` string COMMENT '当天末次展示时间', 
	  `etl_tm` string COMMENT '清洗时间')
COMMENT "recharge_show& recharge_show_end充值页展示轻度汇总表"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
*/
