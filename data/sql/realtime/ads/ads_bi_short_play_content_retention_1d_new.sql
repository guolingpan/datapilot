/*
CREATE TABLE `ads_bi_short_play_content_retention_1d_new` (
  `dt`                    date NOT NULL COMMENT "日期(事件时间）",
  `short_play_code`       varchar(65533) NOT NULL COMMENT "剧code",
  `cost_amt`              decimal(38, 6) NULL COMMENT "消耗($)",
  `play_unt`              int(11) NULL COMMENT "播放人数",
  `unlock_unt`            int(11) NULL COMMENT "解锁人数",
  `eff_watch_unt`         int(11) NULL COMMENT "有效播放人数",
  `eff_watch_unt1`        int(11) NULL COMMENT "第1集播放人数",
  `eff_watch_unt2`        int(11) NULL COMMENT "第2集播放人数",
  `eff_watch_unt10`       int(11) NULL COMMENT "第10集播放人数",
  `eff_watch_unt20`       int(11) NULL COMMENT "第20集播放人数",
  `eff_watch_unt30`       int(11) NULL COMMENT "第30集播放人数",
  `eff_watch_unt40`       int(11) NULL COMMENT "第40集播放人数",
  `eff_watch_unt50`       int(11) NULL COMMENT "第50集播放人数",
  `eff_watch_unt60`       int(11) NULL COMMENT "第60集播放人数",
  `eff_watch_unt70`       int(11) NULL COMMENT "第70集播放人数",
  `eff_watch_unt80`       int(11) NULL COMMENT "第80集播放人数",
  `eff_watch_unt90`       int(11) NULL COMMENT "第90集播放人数",
  `eff_watch_unt100`      int(11) NULL COMMENT "第100集播放人数",
  `eff_watch_unt101`      int(11) NULL COMMENT "第101集播放人数",
  `eff_watch_unt1_l15`    int(11) NULL COMMENT "近15天的第一集有效播放人数",
  `finish_play_unt`       int(11) NULL COMMENT "近15日完播人数",
  `etl_time`              datetime NOT NULL COMMENT "数据更新时间"
) ENGINE=OLAP 
PRIMARY KEY(`dt`, `short_play_code`)
COMMENT "短剧内容留存报表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `short_play_code`)
*/


insert overwrite  ads.ads_bi_short_play_content_retention_1d_new partition(dt='${date_var}')
select
    '${date_var}' dt
    ,t1.short_play_code
    ,max(t4.cost_amt)                      cost_amt                            --消耗
    ,count(distinct t3.watch_unt)            watch_unt                           --播放用户数
    ,count(distinct t3.unlock_unt)           unlock_unt                          --解锁用户数
    ,count(distinct t2.eff_watch_unt)        eff_watch_unt                       --有效播放用户数
    ,count(distinct if(episode = 1  ,t2.eff_watch_unt,null))    eff_watch_unt1
    ,count(distinct if(episode = 2  ,t2.eff_watch_unt,null))    eff_watch_unt2
    ,count(distinct if(episode = 10 ,t2.eff_watch_unt,null))    eff_watch_unt10
    ,count(distinct if(episode = 20 ,t2.eff_watch_unt,null))    eff_watch_unt20
    ,count(distinct if(episode = 30 ,t2.eff_watch_unt,null))    eff_watch_unt30
    ,count(distinct if(episode = 40 ,t2.eff_watch_unt,null))    eff_watch_unt40
    ,count(distinct if(episode = 50 ,t2.eff_watch_unt,null))    eff_watch_unt50
    ,count(distinct if(episode = 60 ,t2.eff_watch_unt,null))    eff_watch_unt60
    ,count(distinct if(episode = 70 ,t2.eff_watch_unt,null))    eff_watch_unt70
    ,count(distinct if(episode = 80 ,t2.eff_watch_unt,null))    eff_watch_unt80
    ,count(distinct if(episode = 90 ,t2.eff_watch_unt,null))    eff_watch_unt90
    ,count(distinct if(episode = 100,t2.eff_watch_unt,null))    eff_watch_unt100
    ,count(distinct if(episode >= 101,t2.eff_watch_unt,null))    eff_watch_unt101
    ,count(distinct eff_watch_unt1_l15)                         eff_watch_unt1_l15
    ,count(distinct finish_play_unt)                            finish_play_unt
    ,now()                                                    etl_time
from  dim.dim_short_play_id_info                t1
left join  (
    select
       w1.short_play_code
      ,w1.episode
      ,bitmap_agg(w1.user_id)          eff_watch_unt
    from dwm.dwm_watch_user_play_time_real_1d   w1
    left join dim.dim_short_play_id_info   w2 on w1.short_play_code = w2.short_play_code
    where dt = '${date_var}' and w1.eff_watch_cnt > 0  and (version_compare(app_version,'1.2.5') >= 0 or version_compare(app_version,'1.2.5') < 0  and w2.total_episodes >= w1.episode )
    group by 1,2
 ) t2 on t1.short_play_code = t2.short_play_code
left join (
    select
       w1.short_play_code
      ,bitmap_agg(if(dt = '${date_var}' , w1.user_id,null))                                              watch_unt
      ,bitmap_agg(if(dt = '${date_var}' and  w1.episode = w1.lock_begin + 1  ,w1.user_id,null))          unlock_unt
      ,bitmap_agg(if(w1.episode = w2.total_episodes  ,w1.user_id,null))                                 finish_play_unt
      ,bitmap_agg(if(episode = 1 and eff_watch_cnt>0,w1.user_id,null))    eff_watch_unt1_l15
    from dwm.dwm_watch_user_play_time_real_1d   w1
    left join dim.dim_short_play_id_info   w2 on w1.short_play_code = w2.short_play_code
    where dt >= date_sub('${date_var}',15) and dt<='${date_var}' and (version_compare(app_version,'1.2.5') >= 0 or version_compare(app_version,'1.2.5') < 0  and w2.total_episodes >= w1.episode )
    group by 1
) t3 on t1.short_play_code = t3.short_play_code
left join (
    select
         short_play_code
        ,sum(cost_amt) cost_amt
    from dwm.dwm_ad_advert_place_cost_1d
    where dt = '${date_var}'
    group by 1
) t4 on t1.short_play_code = t4.short_play_code
group by 1,2



