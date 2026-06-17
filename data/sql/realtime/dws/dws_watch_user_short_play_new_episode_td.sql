/**
create table dws.dws_watch_user_short_play_new_episode_td
(
    dt              date comment '日期(事件时间）',
    user_id         bigint comment '用户id',
    app_language    string comment '界面语言',
    short_play_code bigint comment '短剧code',
    max_episode     bigint comment '最大剧集',
    fst_tm          datetime comment '首次观看时间',
    lst_tm          datetime comment '末次观看时间',
    etl_tm          datetime comment '清洗时间'
) ENGINE = OLAP primary KEY(dt,user_id,app_language,short_play_code)
comment '观看域用户最新剧集累计表'
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(dt,user_id,short_play_code) BUCKETS 2
PROPERTIES (
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false",
"bloom_filter_columns"="user_id,app_language,short_play_code"
);
 */
-- 每日脚本
insert overwrite dws.dws_watch_user_short_play_new_episode_td partition (dt='${date_var}')
select dt, user_id, app_language, short_play_code,
       max(max_episode) as max_episode,
       min(fst_tm) as fst_tm,
       max(lst_tm) as lst_tm,
       now() as etl_tm
from(
        select '${date_var}' as dt,user_id,app_language,short_play_code,max_episode,fst_tm,lst_tm
        from dws.dws_watch_user_short_play_new_episode_td
        where dt=date_sub('${date_var}',interval 1 day )
        union all
        select '${date_var}' as dt,a.user_id,a.app_language,a.short_play_code,
               max(episode) as max_episode,
               min(fst_tm)  as fst_tm,
               max(lst_tm)  as lst_tm
        from dwm.dwm_watch_user_play_time_real_1d a
        where dt='${date_var}'
        group by 1,2,3,4
    )t1
group by 1,2,3,4;

/**
-- 初始化数据
insert overwrite dws.dws_watch_user_short_play_new_episode_td partition (dt='${date_var}')
select '${date_var}' as dt,a.user_id,a.app_language,a.short_play_code,
       max(episode) as max_episode,
       min(fst_tm)  as fst_tm,
       max(lst_tm)  as lst_tm,
       now() as etl_time
from dwm.dwm_watch_user_play_time_real_1d a
where dt<='${date_var}'
group by 1,2,3,4;

 */
