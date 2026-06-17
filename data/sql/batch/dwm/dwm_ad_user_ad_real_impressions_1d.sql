/*

CREATE TABLE `dwm_ad_user_ad_real_impressions_1d`(
  `user_id` bigint COMMENT '用户id',
  `platform` bigint COMMENT '手机系统（androidios)',
  `os_version` varchar(65533) COMMENT '手机具体的系统版本例如 ios17,ios18等',
  `sys_language` varchar(65533) COMMENT '系统语言',
  `app_language` varchar(65533) COMMENT '界面语言',
  `country_code` varchar(65533) COMMENT '国家代码',
  `app_version` varchar(65533) COMMENT 'app版本号',
  `type` varchar(65533) COMMENT '广告类型',
  `ad_placement` varchar(65533) COMMENT '广告场景',
  `ad_unit_name` varchar(65533) COMMENT '广告单元名称',
  `ad_unit_id` varchar(65533) COMMENT '广告单元id',
  `admob_pam_mediation_group_name` varchar(65533) COMMENT 'admob中介组名字',
  `admob_pam_group_key` varchar(65533) COMMENT 'admob-key',
  `admob_pam_group_value` varchar(65533) COMMENT 'admob-value',
  `short_play_code` bigint COMMENT '传剧关联的id',
  `episode` bigint COMMENT '记录剧集数值：第一集~第99集 -1~99',
  `ad_platform` varchar(65533) COMMENT '上传广告聚合平台名称：admob',
  `ad_mediation_name` varchar(65533) COMMENT '上传广告sdk：pangle、applovin等',
  `lock_begin` bigint COMMENT '解锁卡点',
  `reg_tm` string COMMENT '注册日期（年月日-时分秒)',
  `reg_days` bigint COMMENT '(事件时间-注册的日期）可以用来判断是否是新老用户',
  `reg_device_id` varchar(65533) COMMENT '设备id',
  `reg_country_code` varchar(65533) COMMENT '国家编码',
  `reg_platform` bigint COMMENT '平台 1-安卓 2-ios',
  `fst_unlock_sp_id` bigint COMMENT '首次解锁剧id',
  `show_cnt` bigint COMMENT '广告展示次数',
  `fst_tm` string COMMENT '广告首次展示时间',
  `lst_tm` string COMMENT '广告末次展示时间',
  `etl_tm` string COMMENT '')
COMMENT '广告展示 '
PARTITIONED BY (
  `dt` string)


*/


insert overwrite dwm.`dwm_ad_user_ad_real_impressions_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

with order_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
                get_json_object(a.event_extra,'$.type')               as  `type`,
                get_json_object(a.event_extra,'$.ad_placement')       as  ad_placement,

                get_json_object(a.event_extra,'$.ad_unit_name')       as  ad_unit_name,
                get_json_object(a.event_extra,'$.ad_unit_id')         as  ad_unit_id,
                get_json_object(a.event_extra,'$.admob_pam_mediation_group_name')         as  admob_pam_mediation_group_name,
                get_json_object(a.event_extra,'$.admob_pam_group_key')         as  admob_pam_group_key,
                get_json_object(a.event_extra,'$.admob_pam_group_value')         as  admob_pam_group_value,
                cast(get_json_object(a.event_extra,'$.reel_id')  as int)          as  short_play_code,
                cast(get_json_object(a.event_extra,'$.episode')  as int)           as  episode,
                get_json_object(a.event_extra,'$.ad_platform')            as  ad_platform,
                get_json_object(a.event_extra,'$.ad_mediation_name')            as  ad_mediation_name,
                cast(get_json_object(a.event_extra,'$.lock_begin') as int)            as  lock_begin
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
            u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
            row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field)  rnk
      from dwd.dwd_flow_app_event_all_user  a
      where a.dt='${date_var}'
      and a.event_name = 'ad_real_impressions' and a.u_device_id is not null
      -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
      ) a
      where rnk = 1
)


select
 a.user_id,
 a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version,  --9
a.`type`,
a.ad_placement,
a.ad_unit_name,
a.ad_unit_id,
a.admob_pam_mediation_group_name,
a.admob_pam_group_key,
a.admob_pam_group_value,
a.short_play_code,
a.episode,
a.ad_platform,
a.ad_mediation_name,
a.lock_begin
,a.u_create_time reg_tm
,datediff(a.dt,a.u_create_time) as reg_days
,a.u_device_id as reg_device_id
,a.u_country_code as reg_country_code
,a.u_platform as reg_platform
,a.u_short_play_id as fst_unlock_sp_id
,sum(1)  show_cnt
,min(server_time) as fst_watch_tm  --  当天首次广告时间
,max(server_time) as lst_watch_tm   -- 当天末次广告时间
,now() as etl_tm
from order_info a
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25
 ;
