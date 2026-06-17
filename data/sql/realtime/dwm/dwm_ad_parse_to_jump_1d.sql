/*


CREATE TABLE `dwm_ad_parse_to_jump_1d`(
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint COMMENT '用户id',
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` bigint COMMENT '手机系统（androidios)',
  `os_version` varchar(65533) COMMENT '手机具体的系统版本例如 ios17,ios18等',
  `sys_language` varchar(65533) COMMENT '系统语言',
  `app_language` varchar(65533) COMMENT '界面语言',
  `country_code` varchar(65533) COMMENT '国家代码',
  `app_version` varchar(65533) COMMENT 'app版本号',
  `short_play_code` bigint COMMENT '剧code',
  `reg_tm` string COMMENT '注册日期（年月日-时分秒)',
  `reg_days` bigint COMMENT '(事件时间-注册的日期）可以用来判断是否是新老用户',
  `reg_device_id` varchar(65533) COMMENT '设备id',
  `reg_country_code` varchar(65533) COMMENT '国家编码',
  `reg_platform` bigint COMMENT '平台 1-安卓 2-ios',
  `fst_unlock_sp_id` bigint COMMENT '首次解锁剧id',
  `duration` bigint COMMENT '本次会话的持续时间',
  `jump_cnt` bigint COMMENT '事件次数',
  `fst_tm` string COMMENT '广告首次上报时间',
  `lst_tm` string COMMENT '广告末次上报时间',
  `etl_tm` string COMMENT '')
 ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "广告域 ， 解析成功-跳转成功"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`) BUCKETS 1


*/



insert overwrite dwm.`dwm_ad_parse_to_jump_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

with ad_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                get_json_object(a.event_extra,'$.reel_id')                   as  `short_play_code`,
                get_json_object(a.event_extra,'$.duration')                   as  `duration`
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
            a.server_time, --  数据上报时间
            row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc )  rnk
      from dwd.dwd_flow_app_event_all_view  a
      where a.dt='${date_var}'
      and a.event_name =  'parse_to_jump'
      -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
      ) a
      where rnk = 1
)


select
a.dt,
a.user_id,
md5(concat_ws('-',a.user_id,a.platform,a.os_version,a.sys_language,a.country_code,a.app_language,a.app_version,a.`short_play_code`)) as md5_key,
a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version,
a.`short_play_code`
,b.create_time reg_tm
,datediff(a.dt,b.create_time) as reg_days
,b.device_id as reg_device_id
,b.country_code as reg_country_code
,b.platform as reg_platform
,b.short_play_id as fst_unlock_sp_id
,sum(duration)  duration
,count(*)  jump_cnt
,min(server_time) as fst_tm  --  当天首次弹窗时间
,max(server_time) as lst_tm   -- 当天末次弹窗时间
,now() as etl_tm
from ad_info a
inner join dim.dim_user_account_view b on a.user_id=b.user_id
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16
 ;
