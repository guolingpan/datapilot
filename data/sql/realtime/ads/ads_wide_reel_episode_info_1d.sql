--   按月分区，一个分桶键 ，使用insert into  来写 


insert overwrite  ads.ads_wide_reel_episode_info_1d partition(dt='${date_var}')
 select  dt,
        reel_id,
        episode,
		sum(play_view) as play_view,
		bitmap_agg(if(tps=2 ,user_id,null)) as  play_user, -- bitmap 
		sum(effected_play_view) as effected_play_view,
		bitmap_agg(if(tps=1 ,user_id,null)) as  effected_play_user, -- bitmap 
		now() as etl_tm
from (
   select 
dt,
short_play_code  as reel_id,
episode,
user_id,
1 as tps,
-- 算次数需要去重一下 event_id
0 as play_view,
sum(eff_watch_cnt) as effected_play_view
from  dwm.dwm_watch_user_reel_cut_1d   a 
 where dt>='${date_var}' and dt<=date_add('${date_var}',interval 1 day ) and
    month(dt)=month('${date_var}')
and eff_watch_cnt >0 -- 有效观看次数（观看时长>=5s的次数）
group by 1,2,3,4,5
union all 
 -- reel_play reel_cut 预告片时因为没有集数有可能出现-1或0
select 
dt,
short_play_code as  reel_id,
 episode,
 user_id ,
 2 as tps,
count(1) as play_view,
0 as effected_play_view
 from dwm.dwm_watch_user_reel_play_1d    
  where dt>='${date_var}' and dt<=date_add('${date_var}',interval 1 day ) and
           month(dt)=month('${date_var}')
group by 1 ,2 ,3,4,5
 )  a 
 where reel_id>0
 group by 1,2,3
union all
 select -- 同分区的历史数据
        dt,reel_id,episode,play_view,play_user,effected_play_view,effected_play_user,etl_tm
 from ads.ads_wide_reel_episode_info_1d
 where dt>=date_trunc('month','${date_var}') and dt<'${date_var}';
 
  
 
 

 
 
 /*
 
 CREATE TABLE ads.ads_wide_reel_episode_info_1d
(
    dt          date not null comment '日期(事件时间）',
    reel_id            int(11) not null comment '剧code',
    episode            int(11) not null  comment"剧集（表示第几集）",
    play_view          int(11) comment"播放次数",
    play_user          bitmap NULL COMMENT "播放用户，bitmap 去重",
    effected_play_view         int(11) NULL COMMENT "有效播放次数",
    effected_play_user          bitmap NULL COMMENT "播放用户，bitmap 去重",
    etl_tm             datetime comment '清洗时间'
) ENGINE = OLAP
 primary KEY(dt,reel_id,episode)
COMMENT "剧集主题，按天统计播放指标数据"
PARTITION BY date_trunc('month', dt)
DISTRIBUTED BY HASH(reel_id,episode) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false"
);
*/