-- CREATE TABLE ads.ads_bi_user_watch_statistics_1d (
--  `dt` date NOT NULL COMMENT "每天",
--  `user_id` bigint NOT NULL COMMENT "用户user_id",
--  `platform` int NOT NULL COMMENT '1：Android ; 2：iOS',
--  `app_language` string NOT NULL COMMENT '语言编码',
--  `short_play_count` int NOT NULL COMMENT '累积观看的剧',
--  `episodes_count` int NOT NULL COMMENT '累积观看的剧集',
--  `id` bigint NOT NULL AUTO_INCREMENT COMMENT "自增id",
--  `etl_tm` datetime NULL COMMENT "清洗时间"
-- ) ENGINE=OLAP
-- primary KEY(`dt`, `user_id`, platform, app_language)
-- COMMENT "用户观看剧集统计"
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(`user_id`) BUCKETS 1
-- PROPERTIES (
-- "fast_schema_evolution" = "true",
-- "replicated_storage" = "true"
-- );

insert into ads.ads_bi_user_watch_statistics_1d (dt,user_id,platform,app_language,short_play_count,episodes_count,etl_tm)
select '${date_var}',a.user_id, a.platform, a.app_language, a.short_play_count, a.episodes_count, now() from (
 select user_id, platform, app_language, count(distinct short_play_code) as short_play_count, count(distinct concat_ws('_',short_play_code, episode)) as episodes_count
 from dwm.dwm_watch_user_play_time_real_1d where dt <= '${date_var}' and eff_watch_cnt > 0 group by 1,2,3) a;