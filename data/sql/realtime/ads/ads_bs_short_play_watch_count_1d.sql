-- CREATE TABLE ads.ads_bs_short_play_watch_count_1d (
--   `dt` date not NULL COMMENT "日期",
--   `short_play_code` string not NULL COMMENT "短剧编码",
--   `short_play_id` bigint not NULL COMMENT "短剧ID",
--   `short_play_name` string not NULL COMMENT "短剧名称",
--   `play_count` int NULL COMMENT "总播放量",
--   `play_user_count` int NULL COMMENT "播放人数",
--   `effective_play_count` int NULL COMMENT "有效播放量",
--   `effective_play_user_count` int NULL COMMENT "有效播放人数",
--   `etl_tm` datetime NULL COMMENT "数据更新时间"
-- ) ENGINE=OLAP
-- primary KEY(`dt`, `short_play_code`, `short_play_id`, short_play_name)
-- comment '短剧播放统计表'
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY hash(dt) BUCKETS 1
-- PROPERTIES (
-- "compression" = "ZSTD",
-- "fast_schema_evolution" = "true",
-- "replicated_storage" = "true"
-- );

insert overwrite ads.ads_bs_short_play_watch_count_1d  partition(dt='${date_var}')
select '${date_var}' as dt,a.short_play_code,b.short_play_id,b.short_play_name,
       sum(watch_cnt) as play_count,
       count(distinct a.user_id) as play_user_count,
       sum(eff_watch_cnt) as effective_play_count,
       count(distinct if(a.eff_watch_cnt>0,a.user_id,null)) as effective_play_user_count,
       now()
from dwm.dwm_watch_user_play_time_real_1d a
         left join dim.dim_short_play_id_info b on a.short_play_code=b.short_play_code
where a.dt='${date_var}' and b.short_play_id is not null and b.short_play_name is not null
group by 1,2,3,4;