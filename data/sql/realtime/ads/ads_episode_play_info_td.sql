-- 11

insert overwrite ads.ads_episode_play_info_td  partition(dt='${date_var}') (dt, reel_id, episode, play_view, play_user, effected_play_view, effected_play_user)
select
'${date_var}' as  dt, 
reel_id ,
episode ,
sum(play_view) play_view,
bitmap_union( play_user) play_user,
sum(effected_play_view) effected_play_view ,
bitmap_union(effected_play_user) effected_play_user 
  from 
  (
  --   查询1d表中昨日的数据-----
   select 
  reel_id ,
  episode ,
    play_view,
 play_user,
  effected_play_view ,
 effected_play_user 
  from  ads.ads_wide_reel_episode_info_1d 
  where 
   dt ='${date_var}'
  union all 
    --   查询td表中前天的数据-----
  select 
  reel_id ,
  episode ,
    play_view,
 play_user,
  effected_play_view ,
 effected_play_user 
  from  ads.ads_episode_play_info_td 
  where 
   dt =date_sub('${date_var}',interval 1 day)
   ) a 
   group by 1,2,3
  ;
  
   
  
  
  
  /* 建表语句 
  
   CREATE TABLE ads.ads_episode_play_info_td
(
    id bigint(20) NOT NULL AUTO_INCREMENT COMMENT "自增id",
	dt          date not null comment '日期(事件时间）',
    reel_id            int(11) not null comment '剧code',
    episode            int(11) not null  comment"剧集（表示第几集）",
    play_view          int(11) comment"播放次数",
    play_user          bitmap NULL COMMENT "播放用户，bitmap 去重",
    effected_play_view         int(11) NULL COMMENT "有效播放次数",
    effected_play_user          bitmap NULL COMMENT "播放用户，bitmap 去重"
) ENGINE = OLAP
 primary KEY(id,dt,reel_id,episode)
COMMENT "剧集主题，历史统计播放指标数据，保留近30天"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(reel_id,episode) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
'replicated_storage' = 'true',
"partition_live_number" = "30",
"enable_persistent_index" = "false"
);
 
--   初始化数据-------------------------
 insert into ads.ads_episode_play_info_td (dt, reel_id, episode, play_view, play_user, effected_play_view, effected_play_user)
select
'2024-12-11' as  dt, 
reel_id ,
episode ,
sum(play_view) play_view,
bitmap_union( play_user) play_user,
sum(effected_play_view) effected_play_view ,
bitmap_union(effected_play_user) effected_play_user 
from  ads.ads_wide_reel_episode_info_1d 
 where 
   dt <='2024-12-11'
   group by 1,2,3;
 
 
 */
 
 