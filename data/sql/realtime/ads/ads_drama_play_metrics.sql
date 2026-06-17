/*CREATE TABLE ads.ads_drama_play_metrics (
    `dt` date NOT NULL COMMENT '每天,如2015-07-02',
    `hours` int NOT NULL COMMENT '小时,如1就是0-1区间',
    platform int COMMENT '平台 1-安卓 2-ios',
    short_play_id bigint COMMENT '短剧ID',
    drama_id bigint COMMENT '剧集ID',
    play_fail_count int COMMENT '播放失败的次数',
    start_play_count int COMMENT '开始播放的次数',
    `etl_tm` datetime COMMENT '清洗时间',
    play_fail_user int COMMENT '播放失败的用户数',
    start_play_user int COMMENT '开始播放的用户数'
) ENGINE=OLAP
duplicate KEY(`dt`, `hours`)
COMMENT "剧集播放指标数据表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `hours`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);*/

insert overwrite ads.ads_drama_play_metrics partition(dt='${date_var}')
with play as (
select hour(server_time) as hours,platform,get_json_object(event_extra,'$.reel_id') as short_play_code,count(event_id) as start_play_count,count(distinct user_id) as start_play_user
from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name = 'enter_reel_play' group by 1,2,3
), fail as (
select hour(server_time) as hours,platform,get_json_object(event_extra,'$.reel_id') as short_play_code,count(event_id) as play_fail_count,count(distinct user_id) as play_fail_user
from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name = 'reel_play_fail' group by 1,2,3
), metric as (
select coalesce(a.hours,b.hours) hours,coalesce(a.platform,b.platform) platform,coalesce(a.short_play_code,b.short_play_code) short_play_code,a.start_play_count,b.play_fail_count,a.start_play_user,b.play_fail_user
from play a full outer join fail b on a.hours = b.hours and a.platform = b.platform and a.short_play_code = b.short_play_code
)
select '${date_var}' as dt,a.hours,a.platform,b.short_play_id,null as drama_id,ifnull(a.play_fail_count,0) play_fail_count,ifnull(a.start_play_count,0) start_play_count,now() as etl_tm,ifnull(a.play_fail_user,0) play_fail_user,ifnull(a.start_play_user,0) start_play_user
from metric a left join dim.dim_short_play_id_info b on a.short_play_code = b.short_play_code
