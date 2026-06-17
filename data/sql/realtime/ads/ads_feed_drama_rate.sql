-- 111
 

insert overwrite ads.ads_feed_drama_rate  partition(dt='${date_var}') (dt, short_play_id, drama_id, episode_num, drama_type, effective_rate, end_rate)
with reel_play as (
-- ===========================第一段：reel_play 事件指标已经写好 ===================================
select a.reel_id as short_play_code,
       a.episode,
       a.play_user as cn_reel_play, -- 历史去重用户数--------------------
       b.cns_feed_immersion 
from
(
select  reel_id ,episode ,bitmap_count(play_user) play_user
 from ads.ads_episode_play_info_td
where dt ='${date_var}'
) a 
left join 
(
--   近7天的详情页剧集浏览次数 -------
select short_play_code,
       episode,
       sum(watch_cnt) as  cns_feed_immersion 
from  
dwm.dwm_watch_user_reel_play_1d 
where 
dt > date_sub('${date_var}',interval 7 day )
and dt<='${date_var}'
and page_from ='shorts'
and scene ='immersion'  -- 播放页面 --- 
group by 1,2 
) b 
 on a.reel_id=b.short_play_code and a.episode=b.episode
 ) ,
 -- ===================================== playback_progress_track ===========================================
 playback as (
select a.short_play_code,
	   a.episode,
	   a.cn_complete_play,
	   b.cns_feed_effect
from 
(
select short_play_code,
	   episode,
	   count(distinct comp_unt) as cn_complete_play   
from 
dws.dws_watch_epis_playback_progress_track_td 
where dt='${date_var}'
group by 1,2 
) a 
left join 
( -- 关联1d 表 获取近7天的指标----
select short_play_code,
	   episode,
	   sum(watch_30percent_cnt) as cns_feed_effect   
from 
dws.dws_watch_epis_playback_progress_track_1d 
where dt>date_sub('${date_var}',interval 7 day ) and  dt<='${date_var}'
group by 1,2 
) b on a.short_play_code=b.short_play_code and a.episode=b.episode
) 


select  '${date_var}' as dt,
       c.short_play_id  ,
       c.drama_id,
       reel_play.episode as episode_num,
       1 as drama_type,
       ifnull(playback.cns_feed_effect/reel_play.cns_feed_immersion,0) as effective_rate,
       ifnull(playback.cn_complete_play/reel_play.cn_reel_play,0) as end_rate
 from 
reel_play
inner join 
playback
 on reel_play.short_play_code = playback.short_play_code and reel_play.episode = playback.episode
inner join 
dim.dim_short_play_drama_info_view c 
on reel_play.short_play_code=c.short_play_code and  reel_play.episode = c.episode

union all

-- -----------------------近7天的数据------------------------------------
-- 替换成新表
select        '${date_var}' as dt,
	         short_play_id,-- 剧id 
			 trailer_id as drama_id , -- 预告片id
			 null  as  episode_num,
			 2 as drama_type,
			 ifnull(watch_30percent_cnt/watch_cnt,0) as effective_rate,
            0 as end_rate 
from	 (
	select  short_play_id,	trailer_id,
            sum(watch_30percent_cnt) as watch_30percent_cnt,
			sum(watch_cnt) as  watch_cnt
from 
ads.ads_wide_short_play_trailer_info_1d
where dt>date_sub('${date_var}',interval 7 day ) and  dt<='${date_var}'
group by 1,2
) a ;




/*


 CREATE TABLE ads.ads_feed_drama_rate
(
    dt          date not null comment '日期(事件时间）',
    short_play_id            int(11) not null comment '剧id',
	drama_id           int(11) not null  comment"集id",
    episode_num            int(11)  default null  comment"剧集（表示第几集）",
    id                 bigint(20) NOT NULL AUTO_INCREMENT COMMENT "自增id",
    drama_type          int(11) comment"1:正片 2：预告片",
    effective_rate          decimal(20,3) NULL COMMENT "有效播放率",
    end_rate          decimal(20,3)  NULL COMMENT "完播率"
) ENGINE = OLAP
 primary KEY(dt,short_play_id,drama_id)
COMMENT "剧集主题，正片和预告片历史统计播放指标数据，保留近30天"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(short_play_id,drama_id) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
'replicated_storage' = 'true',
"partition_live_number" = "30",
"enable_persistent_index" = "false"
);
 
 */
