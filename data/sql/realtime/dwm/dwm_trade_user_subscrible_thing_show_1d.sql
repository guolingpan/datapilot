/*

CREATE TABLE `dwm_trade_user_subscrible_thing_show_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` varchar(65533) NULL COMMENT "手机系统（androidios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",


  `amount` decimal(20,6) NULL COMMENT "充值金额",
  `scene` varchar(65533) NULL COMMENT "场景",
  `product_id` bigint(20) NULL COMMENT "商品ID",
  `Monetization_ID` bigint(20) NULL COMMENT "变现策略ID",
  `Audience_ID` bigint(20) NULL COMMENT "受众ID",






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
COMMENT "订阅商品显示"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`) BUCKETS 1


*/


set query_timeout = 900;
SET enable_spill = true;



insert overwrite dwm.`dwm_trade_user_subscrible_thing_show_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

with order_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                get_json_object(a.event_extra,'$.amount')                  as  `amount`,
                get_json_object(a.event_extra,'$.scene')                   as  scene,
                get_json_object(a.event_extra,'$.product_id')              as  product_id,
                get_json_object(a.event_extra,'$.Monetization_ID')         as  Monetization_ID,
                get_json_object(a.event_extra,'$.Audience_ID')             as  Audience_ID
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
      and a.event_name =  'subscribe_thing_show'
      -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
      qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1

      ) a
)


select
 a.dt,
 a.user_id,
 md5(concat_ws('-',
   a.user_id,a.platform,a.os_version,a.sys_language,a.country_code,a.app_language,a.app_version,a.`amount`,a.scene,a.product_id,a.Monetization_ID,a.Audience_ID
)) as md5_key,
 a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version


,a.`amount`
,a.scene
,a.product_id
,a.Monetization_ID
,a.Audience_ID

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
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20
 ;
