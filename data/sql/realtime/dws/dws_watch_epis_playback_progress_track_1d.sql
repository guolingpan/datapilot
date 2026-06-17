
insert overwrite  dws.dws_watch_epis_playback_progress_track_1d partition(dt='${date_var}')
select dt,
short_play_code,
episode,
bitmap_agg( if( watch_100percent_cnt >0,user_id,null)) as comp_unt,-- 观看100%的用户数
sum( cns_feed_effect) as watch_30percent_cnt, -- Feed流有效播放次数 观看进度30%以上的次数--------------
now() as   etl_tm 
from 
(
select  
dt,
short_play_code,
episode,
user_id,
sum(case when page_from='shorts' and watch_progress_percent>=30 and scene='immersion' then watch_cnt end ) as  cns_feed_effect,-- Feed流有效播放次数
sum(if(watch_progress_percent=100 ,watch_cnt,0)) as watch_100percent_cnt
from 
dwm.dwm_watch_user_playback_progress_track_1d
where dt>='${date_var}' and dt<=date_add('${date_var}',interval 1 day ) and
      month(dt)=month('${date_var}')
-- and short_play_code =711379 and episode=6
group by 1,2,3,4 
) a 
where short_play_code>0
group by 1,2,3
union all
select -- 同分区的历史数据
       dt,short_play_code,episode,comp_unt,watch_30percent_cnt,etl_tm
from dws.dws_watch_epis_playback_progress_track_1d
where dt>=date_trunc('month','${date_var}') and dt<'${date_var}';



/*
11
 CREATE TABLE  dws.dws_watch_epis_playback_progress_track_1d
(
    dt          date not null comment '日期(事件时间）',
    short_play_code            int(11) not null comment '剧code',
    episode            int(11) not null  comment"剧集（表示第几集）",
    comp_unt           bitmap  comment"完播人数，bitmap",
    watch_30percent_cnt  int(11) NULL COMMENT "播放进度超过30%的次数",
    etl_tm             datetime comment '清洗时间'
) ENGINE = OLAP
 primary KEY(dt,short_play_code,episode)
COMMENT "剧集主题，按天统计播放进度指标数据"
PARTITION BY date_trunc('month', dt)
DISTRIBUTED BY HASH(short_play_code,episode) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false"
);

*/


 

/*
后期建模脚本 

insert into  dws.dws_watch_epis_playback_progress_track_1d
select dt,
short_play_code,
episode,
count(distinct  if( watch_100percent_cnt >0,user_id,null)) as comp_unt,-- 观看100%的用户数
sum( cns_feed_effect) as watch_feed_cnt, -- Feed流有效播放次数 观看进度30%以上的次数--------------
sum( watch_30percent_cnt) as watch_30percent_cnt, --  观看进度30%以上的次数--------------
sum( watch_60percent_cnt) as watch_60percent_cnt, --  观看进度60%以上的次数--------------
sum( watch_90percent_cnt) as watch_90percent_cnt, --  观看进度90%以上的次数--------------
sum( watch_95percent_cnt) as watch_95percent_cnt, --  观看进度95%以上的次数--------------
sum( watch_100percent_cnt) as watch_100percent_cnt, --  观看进度100%以上的次数--------------
sum( watch_cnt) as watch_cnt, --  观看次数--------------
now() as   etl_tm 
from 
(
select  
a.dt,
b.short_play_id,
a.short_play_code,
a.episode,
a.user_id,
sum(case when a.page_from='shorts' and a.watch_progress_percent>=30 and a.scene='immersion' then a.watch_cnt end ) as  cns_feed_effect,-- Feed流有效播放次数
sum(if(a.watch_progress_percent>=30 ,a.watch_cnt,0)) as watch_30percent_cnt,
sum(if(a.watch_progress_percent>=60 ,a.watch_cnt,0)) as watch_60percent_cnt,
sum(if(a.watch_progress_percent>=90 ,a.watch_cnt,0)) as watch_90percent_cnt,
sum(if(a.watch_progress_percent>=95 ,a.watch_cnt,0)) as watch_95percent_cnt,
sum(if(a.watch_progress_percent=100 ,a.watch_cnt,0)) as watch_100percent_cnt,
sum(a.watch_cnt) as watch_cnt,
from 
dwm.dwm_watch_user_playback_progress_track_1d a 
inner join 
dim.dim_short_play_id_info  b 
 on a.short_play_code=b.short_play_code
where a.dt='${date_var}'
-- and short_play_code =711379 and episode=6
group by 1,2,3,4 
) a 
 
group by 1,2,3
;
*/


/*
-- 初始脚本-------------------
insert into  dws.dws_watch_epis_playback_progress_track_1d
select  
dt,
short_play_code,
    episode,
bitmap_agg(if( playback_progress_100_cnt >0,user_id,null) ) as comp_unt,-- 观看100%的用户数
sum( cns_feed_effect) as watch_30percent_cnt, --  观看30s以上的次数--------------
now() as etl_tm 
from (
select 
a.dt,
cast(get_json_object(a.event_extra,'$.reel_id') as int) as short_play_code,
get_json_object(a.event_extra,'$.episode') as episode,
b.user_id,
count(distinct   
		    case when get_json_object(a.event_extra,'$.from') ='shorts'
            and  get_json_object(a.event_extra,'$.watch_progress_percent')  >=30
            and get_json_object(a.event_extra,'$.scene') = 'immersion' then a.event_id end) as cns_feed_effect,
  count( if(get_json_object(a.event_extra,'$.watch_progress_percent') = 100,1,null)) as playback_progress_100_cnt	
from dwd.dwd_flow_app_event_all_view  a 
inner join -- 过滤掉脏数据 用户 -- 
dim.dim_user_account_view b on a.user_code=b.user_code
 where 
dt='${date_var}'
and  event_name = 'playback_progress_track'
group by 1,2,3,4
) a 
where short_play_code>0
group by 1,2,3
;
*/