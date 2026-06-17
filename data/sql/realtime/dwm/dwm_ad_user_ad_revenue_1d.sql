insert overwrite dwm.`dwm_ad_user_ad_revenue_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
with ad_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                get_json_object(a.event_extra,'$.type')                   as  `type`,
                get_json_object(a.event_extra,'$.ad_placement')           as  `ad_placement`,
                get_json_object(a.event_extra,'$.ad_placement_type')      as  `ad_placement_type`,
                get_json_object(a.event_extra,'$.ecpm')                   as  `ecpm`,
                get_json_object(a.event_extra,'$.ad_unit_name')           as  `ad_unit_name`,
                get_json_object(a.event_extra,'$.ad_unit_id')             as  `ad_unit_id`,
                get_json_object(a.event_extra,'$.reel_id')                as  `short_play_code`,
                get_json_object(a.event_extra,'$.episode')                as  `episode`,
                get_json_object(a.event_extra,'$.ad_platform')            as  `ad_platform`,
                get_json_object(a.event_extra,'$.ad_mediation_name')      as  `ad_mediation_name`,
                get_json_object(a.event_extra,'$.ad_mediation_name_abbr') as  `ad_mediation_name_abbr`,
                get_json_object(a.event_extra,'$.level')                  as  `level_num`,
                get_json_object(a.event_extra,'$.level_type')             as  `level_type`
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
      and a.event_name =  'ad_revenue'
      -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
      ) a
      where rnk = 1
)





select
a.dt,
 a.user_id,
 md5(concat_ws('-',
    a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version
  ,a.`type`
  ,a.ad_placement
  ,a.ad_placement_type
  ,a.ad_unit_name
  ,a.ad_unit_id
  ,a.short_play_code
  ,a.episode
  ,a.ad_platform
  ,a.ad_mediation_name
  ,a.ad_mediation_name_abbr
  ,a.level_num
  ,a.level_type

  ,adm.id
  ,adm.campaign_id
  ,adm.ad_id

  ,adm5.id
  ,adm5.campaign_id
  ,adm5.ad_id

)) as md5_key,
 a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version,
 a.`type`
,a.ad_placement
,a.ad_placement_type
,a.ad_unit_name
,a.ad_unit_id
,cast(a.short_play_code as bigint) short_play_code
,cast(a.episode as bigint) episode
,a.ad_platform
,a.ad_mediation_name
,a.ad_mediation_name_abbr
,a.level_num
,a.level_type

,b.create_time reg_tm
,datediff(a.dt,b.create_time) as reg_days
,b.device_id as reg_device_id
,b.country_code as reg_country_code
,b.platform as reg_platform
,b.short_play_id as fst_unlock_sp_id

,adm.id            as ad_match_id
,adm.campaign_id
,adm.ad_id         as ad_id

,adm5.id           as ad_match_id_v5
,adm5.campaign_id  as campaign_id_v5
,adm5.ad_id        as ad_id_v5


,sum(1)  revenue_cnt
,sum( if(app_version in ('1.0.9','1.1.0') ,ecpm/1000000,ecpm)        )  ecpm
,min(server_time) as fst_revenue_tm  --  当天首次广告时间
,max(server_time) as lst_revenue_tm   -- 当天末次广告时间
,now() as etl_tm
from ad_info a
join dim.dim_user_account_view b on a.user_id=b.user_id
left join  (-- 具体匹配
    select id, user_id, campaign_id,ad_id, create_time, create_time2
    from(
        select id, user_id, campaign_id,ad_id, create_time,lead(create_time,1,'9999-12-31 23:59:59') over(partition by user_id order by create_time)  create_time2
        from dwd.dwd_ad_bs_ad_match_view
        where  is_valid_report_v3 = 1 and trim(campaign_id) <>  ''
    ) t
) adm  on a.user_id = adm.user_id and a.server_time >=adm.create_time and a.server_time <adm.create_time2
left join  (-- 具体匹配
    select id, user_id, campaign_id,ad_id, create_time, create_time2
    from(
        select id, user_id, campaign_id,ad_id, create_time,lead(create_time,1,'9999-12-31 23:59:59') over(partition by user_id order by create_time)  create_time2
        from dwd.dwd_ad_bs_ad_match_view
        where  is_valid_report_v5 = 1 and trim(campaign_id) <>  ''
    ) t
) adm5  on a.user_id = adm5.user_id and a.server_time >=adm5.create_time and a.server_time <adm5.create_time2
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33


/*

CREATE TABLE dwm.`dwm_ad_user_ad_revenue_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` bigint(20) NULL COMMENT "手机系统（androidios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
  `type` varchar(65533) NULL COMMENT "广告类型",
  `ad_placement` varchar(65533) NULL COMMENT "广告场景",
  `ad_placement_type` varchar(65533) NULL COMMENT "广告场景",
  `ad_unit_name` varchar(65533) NULL COMMENT "广告单元名称",
  `ad_unit_id` varchar(65533) NULL COMMENT "广告单元",
  `short_play_code` bigint(20) NULL COMMENT "传剧关联的id",
  `episode` bigint(20) NULL COMMENT "记录剧集数值：第一集~第99集 -1~99",
  `ad_platform` varchar(65533) NULL COMMENT "上传广告聚合平台名称：admob",
  `ad_mediation_name` varchar(65533) NULL COMMENT "上传广告sdk：pangle、applovin等",
  `ad_mediation_name_abbr` varchar(65533) NULL COMMENT "上传广告adpater的类名类名解析出来的简称：admob、facebook等",
  `level_num` varchar(65533) NULL COMMENT "对照组0 实验组a 1 实验组b 2 实验组c 3",
  `level_type` varchar(65533) NULL COMMENT "广告AB测试：ad_test（1.2.5）",
  `reg_tm` varchar(65533) NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` bigint(20) NULL COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533) NULL COMMENT "设备id",
  `reg_country_code` varchar(65533) NULL COMMENT "国家编码",
  `reg_platform` bigint(20) NULL COMMENT "平台 1-安卓 2-ios",
  `fst_unlock_sp_id` bigint(20) NULL COMMENT "首次解锁剧id",

  `ad_match_id` bigint(20) NULL COMMENT "归因id",
  `campaign_id` varchar(65533) NULL COMMENT "广告系列id",
  `ad_id` varchar(65533) NULL COMMENT "广告id",

  `ad_match_id_v5` bigint(20) NULL COMMENT "v5归因id",
  `campaign_id_v5` varchar(65533) NULL COMMENT "v5广告系列id",
  `ad_id_v5` varchar(65533) NULL COMMENT "v5广告id",

  `revenue_cnt` bigint(20) NULL COMMENT "广告上报次数",
  `ecpm` decimal(20, 6) NULL COMMENT "广告收入",
  `fst_tm` varchar(65533) NULL COMMENT "广告首次上报时间",
  `lst_tm` varchar(65533) NULL COMMENT "广告末次上报时间",
  `etl_tm` varchar(65533) NULL COMMENT ""
) ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "广告域 ， 广告展示后有收益回传"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`) BUCKETS 5


*/