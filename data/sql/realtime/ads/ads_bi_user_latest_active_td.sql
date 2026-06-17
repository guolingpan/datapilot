-- CREATE TABLE ads.ads_bi_user_latest_active_td (
--   `dt` date NOT NULL COMMENT "每天",
--   `user_id` bigint NOT NULL COMMENT "用户user_id",
--   `id` bigint NOT NULL AUTO_INCREMENT COMMENT "自增id",
--   `last_active_time` datetime comment "最后一次app_start的时间",
--   `etl_tm` datetime NULL COMMENT "清洗时间"
-- ) ENGINE=OLAP
-- primary KEY(`dt`, `user_id`)
-- COMMENT "活跃用户数据表"
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(`user_id`) BUCKETS 3
-- PROPERTIES (
-- "fast_schema_evolution" = "true",
-- "replicated_storage" = "true",
-- "replication_num" = "3"
-- );

insert into ads.ads_bi_user_latest_active_td (dt,user_id,last_active_time,etl_tm)
select '${date_var}',a.user_id, a.last_active_time, now() from (
   select a.user_id, a.last_active_time from (
         select
             user_id,
             last_active_time
         from ads.ads_bi_user_latest_active_td
         where dt=date(date_sub('${date_var}', interval 1 day))
       UNION all
       select
           user_id,
           last_active_time
       from ads.ads_bi_user_latest_active_1d
       where dt='${date_var}') a
    qualify row_number()over(partition by a.user_id order by a.last_active_time desc ) =1
) a;