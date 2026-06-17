-- CREATE TABLE ads.ads_bi_user_latest_active_1d (
--   `dt` date NOT NULL COMMENT "每天",
--   `user_id` bigint NOT NULL COMMENT "用户user_id",
--   `last_active_time` datetime comment "最后一次app_start的时间",
--   `etl_tm` datetime NULL COMMENT "清洗时间"
-- ) ENGINE=OLAP
-- DUPLICATE KEY(`dt`, `user_id`)
-- COMMENT "每日活跃用户数据表"
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(`user_id`) BUCKETS 1
-- PROPERTIES (
-- "fast_schema_evolution" = "true",
-- "replicated_storage" = "true",
-- "replication_num" = "3"
-- );


insert overwrite ads.ads_bi_user_latest_active_1d partition(dt = '${date_var}')
select '${date_var}',a.user_id, a.server_time, now()
from ( select
           a.user_id,
           a.server_time
       from dwd.dwd_flow_app_event_all_view  a
       where a.dt='${date_var}'
         and a.event_name = 'app_start'
           qualify row_number()over(partition by a.user_id order by a.server_time desc ) =1
     ) a;