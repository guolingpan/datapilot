/*CREATE TABLE ads.ads_ad_scene_metrics (
  `dt` date NOT NULL COMMENT '每天,如2015-07-02',
  `hours` int NOT NULL COMMENT '小时,如1就是0-1区间',
  platform int COMMENT '平台 1-安卓 2-ios',
  `ads_type` string COMMENT '广告类型 reward-激励视频 native-原生 interstitial-插屏 appopen-开屏(1.2.5)',
  `ads_scene_show_count` int COMMENT '展示数(广告场景)',
  `ads_scene_count` int COMMENT '场景数(广告场景)',
  `etl_tm` datetime COMMENT '清洗时间'
) ENGINE=OLAP
duplicate KEY(`dt`, `hours`)
COMMENT "广告场景指标数据表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `hours`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);*/

insert overwrite ads.ads_ad_scene_metrics partition(dt='${date_var}')
select '${date_var}' as dt,a.hours,a.platform,'reward' as ads_type,
count(if (a.event_name = 'ad_real_impressions' and get_json_object(a.event_extra,'$.type') = 'reward',a.user_id,null)) as ads_scene_show_count,
count(case when version_compare(a.app_version,'1.2.3')=-1 then if(a.event_name='watch_ad_click',a.user_id,null)
else if(a.event_name = 'ad_placement_show' and get_json_object(a.event_extra,'$.type') = 'reward',a.user_id,null) end) as ads_scene_count,
now() as etl_tm
from (
select hour(server_time) as hours,platform,user_id,event_name,event_extra,app_version from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name in ('ad_real_impressions','watch_ad_click','ad_placement_show')
) a group by 1,2,3,4
union all
select '${date_var}' as dt,a.hours,a.platform,'native' as ads_type,
count(if (a.event_name = 'ad_real_impressions' and get_json_object(a.event_extra,'$.type') = 'native',a.user_id,null)) as ads_scene_show_count,
count(if(a.event_name = 'ad_placement_show' and get_json_object(a.event_extra,'$.type') = 'native',a.user_id,null)) as ads_scene_count,
now() as etl_tm
from (
select hour(server_time) as hours,platform,user_id,event_name,event_extra from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name in ('ad_real_impressions','ad_placement_show')
) a group by 1,2,3,4
union all
select '${date_var}' as dt,a.hours,a.platform,'interstitial' as ads_type,
count(if (a.event_name = 'ad_real_impressions' and get_json_object(a.event_extra,'$.type') = 'interstitial',a.user_id,null)) as ads_scene_show_count,
count(if(a.event_name = 'ad_placement_show' and get_json_object(a.event_extra,'$.type') = 'interstitial',a.user_id,null)) as ads_scene_count,
now() as etl_tm
from (
select hour(server_time) as hours,platform,user_id,event_name,event_extra from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name in ('ad_real_impressions','ad_placement_show')
) a group by 1,2,3,4
union all
select '${date_var}' as dt,a.hours,a.platform,'appopen' as ads_type,
count(if (a.event_name = 'ad_real_impressions' and get_json_object(a.event_extra,'$.type') = 'appopen',a.user_id,null)) as ads_scene_show_count,
count(if(a.event_name = 'ad_placement_show' and get_json_object(a.event_extra,'$.type') = 'appopen',a.user_id,null)) as ads_scene_count,
now() as etl_tm
from (
select hour(server_time) as hours,platform,user_id,event_name,event_extra from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name in ('ad_real_impressions','ad_placement_show')
) a group by 1,2,3,4