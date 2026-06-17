/*

CREATE TABLE `dwm_ad_user_ad_real_impressions_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` varchar(65533) NULL COMMENT "手机系统（androidios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",

  `type` varchar(65533) NULL COMMENT "广告类型",
  `ad_placement` varchar(65533) NULL COMMENT "广告场景",
  `ad_unit_name` varchar(65533) NULL COMMENT "广告单元名称",
  `ad_unit_id` varchar(65533) NULL COMMENT "广告单元id",
  `admob_pam_mediation_group_name` varchar(65533) NULL COMMENT "admob中介组名字",
  `admob_pam_group_key` varchar(65533) NULL COMMENT "admob-key",
  `admob_pam_group_value` varchar(65533) NULL COMMENT "admob-value",
  `short_play_code` varchar(65533) NULL COMMENT "传剧关联的id",
  `episode` varchar(65533) NULL COMMENT "记录剧集数值：第一集~第99集 -1~99",
  `ad_platform` varchar(65533) NULL COMMENT "上传广告聚合平台名称：admob",
  `ad_mediation_name` bigint(20) NULL COMMENT "上传广告sdk：pangle、applovin等",
  `lock_begin` bigint(20) NULL COMMENT "解锁卡点",
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` bigint(20) NULL COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533) NULL COMMENT "设备id",
  `reg_country_code` varchar(65533) NULL COMMENT "国家编码",
  `reg_platform` int(11) NULL COMMENT "平台 1-安卓 2-ios",
  `fst_unlock_sp_id` bigint(20) NULL COMMENT "首次解锁剧id",
  `show_cnt` bigint(20) NULL COMMENT "广告展示次数",
  `fst_tm` datetime NULL COMMENT "广告首次展示时间",
  `lst_tm` datetime NULL COMMENT "广告末次展示时间",
  `etl_tm` datetime NULL COMMENT ""
) ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "广告展示 "
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`) BUCKETS 1


*/


set query_timeout = 900;
SET enable_spill = true;



insert overwrite dwm.`dwm_ad_user_ad_real_impressions_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

with order_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                get_json_object(a.event_extra,'$.type')               as  `type`,
                get_json_object(a.event_extra,'$.ad_placement')       as  ad_placement,

                get_json_object(a.event_extra,'$.ad_unit_name')       as  ad_unit_name,
                get_json_object(a.event_extra,'$.ad_unit_id')         as  ad_unit_id,
                get_json_object(a.event_extra,'$.admob_pam_mediation_group_name')         as  admob_pam_mediation_group_name,
                get_json_object(a.event_extra,'$.admob_pam_group_key')         as  admob_pam_group_key,
                get_json_object(a.event_extra,'$.admob_pam_group_value')         as  admob_pam_group_value,
                get_json_object(a.event_extra,'$.reel_id')            as  short_play_code,
                get_json_object(a.event_extra,'$.episode')            as  episode,
                get_json_object(a.event_extra,'$.ad_platform')            as  ad_platform,
                get_json_object(a.event_extra,'$.ad_mediation_name')            as  ad_mediation_name,
                get_json_object(a.event_extra,'$.lock_begin')            as  lock_begin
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
      where a.dt='${date_var}'
      and a.event_name = 'ad_real_impressions'
      -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
      qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1

      ) a
)


select
 a.dt,
 a.user_id,
 md5(concat_ws('-',
   a.user_id,a.platform,a.os_version,a.sys_language,a.country_code,a.app_language,a.app_version,a.`type`,a.ad_placement,a.ad_unit_name,a.ad_unit_id,a.admob_pam_mediation_group_name,a.admob_pam_group_key,a.admob_pam_group_value,a.short_play_code,a.episode,a.ad_platform,a.ad_mediation_name,a.lock_begin
)) as md5_key,
 a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version,  --9


case when a.`type` = 'adtype.interstitial' then 'interstitial'
     when a.`type` = 'adtype.native'       then 'native'
     when a.`type` = 'adtype.reward'       then 'reward'
     else a.type end type,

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
,b.create_time reg_tm
,datediff(a.dt,b.create_time) as reg_days
,b.device_id as reg_device_id
,b.country_code as reg_country_code
,b.platform as reg_platform
,b.short_play_id as fst_unlock_sp_id
,sum(1)  show_cnt
,min(server_time) as fst_watch_tm  --  当天首次广告时间
,max(server_time) as lst_watch_tm   -- 当天末次广告时间
,now() as etl_tm
from order_info a
inner join dim.dim_user_account_view b on a.user_id=b.user_id
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27
 ;
