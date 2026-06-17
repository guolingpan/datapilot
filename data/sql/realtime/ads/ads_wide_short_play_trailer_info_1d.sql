
delete from ads.ads_wide_short_play_trailer_info_1d where dt='${date_var}';

   insert into  ads.ads_wide_short_play_trailer_info_1d
select      a.dt,
	        b.short_play_id,-- 剧id 
			b.trailer_id, -- 预告片id
			sum(a.watch_cnt) as watch_cnt,
			sum(a.watch_30percent_cnt) as  watch_30percent_cnt,
			now() as etl_tm 
	from (
	-- --------预告片 播放进度数据----------------
select dt,short_play_code,user_id,
       sum( watch_cnt) as watch_cnt, -- 预告片观看次数 
	   sum(if(watch_progress_percent>=30,watch_cnt,0)) as watch_30percent_cnt	-- 预告片有效观看次数
from dwm.dwm_watch_user_playback_progress_track_1d
 where 
dt='${date_var}' and  type  = 'trailer'
group by 1,2,3 

union all 
	-- --------预告片 reel_play  播放数据----------------
select 
dt,
short_play_code,
user_id,
sum(watch_cnt) as watch_cnt,
0 as  watch_30percent_cnt --  reel_play 这个事件没有播放进度记录 
from dwm.dwm_watch_user_reel_play_1d
 where 
dt='${date_var}'
and type='trailer' --  预告片 
group  by 1 ,2,3 
) a 
inner join 
-- ---- 预告片的剧id 信息 ---- 
dim.dim_short_play_trailer_info_view b 
on a.short_play_code=b.trailer_id  
group by 1,2 ,3
;



/*

	
	CREATE TABLE ads.ads_wide_short_play_trailer_info_1d
(
	dt          date not null comment '日期(事件时间）',
    short_play_id    int(11) not null comment '剧id',
	trailer_id         int(11) not null comment '预告片剧id', 
    watch_cnt            int(11) not null  comment"剧集（表示第几集）",
    watch_30percent_cnt         int(11) NULL COMMENT "播放进度超过30%的次数",
    etl_tm         datetime COMMENT "清洗时间"
) ENGINE = OLAP
 primary KEY(dt,short_play_id,trailer_id)
COMMENT "预告片剧主题，按天统计预告片播放进度数据"
DISTRIBUTED BY HASH(short_play_id) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"partition_live_number" = "30",
"enable_persistent_index" = "false"
);
	*/