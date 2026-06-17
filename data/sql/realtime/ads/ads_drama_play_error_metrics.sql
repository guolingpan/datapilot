/*CREATE TABLE ads.ads_drama_play_error_metrics (
  `dt` date NOT NULL COMMENT '每天,如2015-07-02',
  `hours` int NOT NULL COMMENT '小时,如1就是0-1区间',
  platform int COMMENT '平台 1-安卓 2-ios',
  short_play_id bigint COMMENT '短剧ID',
  drama_id bigint COMMENT '剧集ID',
  `error_code` string COMMENT '错误码',
  play_fail_count int COMMENT '播放失败的次数',
  play_fail_user int COMMENT '播放失败的用户数',
  `etl_tm` datetime COMMENT '清洗时间'
) ENGINE=OLAP
duplicate KEY(`dt`, `hours`)
COMMENT "剧集播放指标错误统计数据表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `hours`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);*/

insert overwrite ads.ads_drama_play_error_metrics partition(dt='${date_var}')
with fail as (
    select hour(server_time) as hours,platform,get_json_object(event_extra,'$.reel_id') as short_play_code,get_json_object(event_extra,'$.error_code') as error_code,
    count(event_id) as play_fail_count,count(distinct user_id) as play_fail_user
from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name = 'reel_play_fail' group by 1,2,3,4
    )
select '${date_var}' as dt,a.hours,a.platform,b.short_play_id,null as drama_id,a.error_code,ifnull(a.play_fail_count,0) play_fail_count,ifnull(a.play_fail_user,0) play_fail_user,now() as etl_tm
from fail a left join dim.dim_short_play_id_info b on a.short_play_code = b.short_play_code