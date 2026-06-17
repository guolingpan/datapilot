
insert overwrite dws.dws_watch_epis_playback_progress_track_td  partition(dt='${date_var}')  
select '${date_var}' as dt,
       short_play_code,
	   episode,
	   bitmap_union(comp_unt) as comp_unt,
	   sum(watch_30percent_cnt) as watch_30percent_cnt,
	   now() as etl_tm 
from (
-- --------------筛选出昨日的数据------------------
select 
    short_play_code        ,
    episode             ,
    comp_unt          ,
    watch_30percent_cnt  
from 	
 dws.dws_watch_epis_playback_progress_track_1d
 where 
 dt='${date_var}'
 union  all 
 -- --------------筛选出前天的数据------------------
select 
    short_play_code        ,
    episode             ,
    comp_unt          ,
    watch_30percent_cnt  
from 	
 dws.dws_watch_epis_playback_progress_track_td
 where 
 dt=date_sub('${date_var}',interval 1 day )
 ) a 
 group by 
 1,2,3;
 
 
 /* 
 
 CREATE TABLE dws.dws_watch_epis_playback_progress_track_td
(
	dt          date not null comment '日期(事件时间）',
    short_play_code            int(11) not null comment '剧code',
    episode            int(11) not null  comment"剧集（表示第几集）",
    comp_unt          bitmap NULL COMMENT "完播人数，bitmap",
    watch_30percent_cnt         int(11) NULL COMMENT "播放进度超过30%的次数",
    etl_tm         datetime COMMENT "清洗时间"
) ENGINE = OLAP
 primary KEY(dt,short_play_code,episode)
COMMENT "剧集主题，历史统计播放进度指标数据，保留近30天"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(short_play_code,episode) BUCKETS 10
PROPERTIES (
"compression" = "ZSTD",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"partition_live_number" = "30",
"enable_persistent_index" = "false"
);


 insert into dws.dws_watch_short_play_playback_progress_track_td 
 select '2024-12-11' 
       as dt,
       short_play_code,
	   episode,
	   bitmap_union(comp_unt) as comp_unt,
	   sum(watch_30percent_cnt) as watch_30percent_cnt,
	   now() as etl_tm 
	   from 
	    dws.dws_watch_short_play_playback_progress_track_1d
 where 
 dt>='2024-12-09' and dt<='2024-12-11'   
 group by 1,2,3

*/