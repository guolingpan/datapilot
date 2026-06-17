-- CREATE TABLE ads.ads_bi_user_login_device_1d (
--  `dt` date NOT NULL COMMENT '日期，分区字段',
--  `user_id` bigint NOT NULL COMMENT '用户id',
--  platform int COMMENT '平台 1-安卓 2-ios',
--  `device_id` string NULL COMMENT '设备id',
--  `device_model` string NULL COMMENT '设备型号',
--  login_time datetime COMMENT 'login事件的server_time字段',
--  `etl_tm` datetime COMMENT '清洗时间'
-- ) ENGINE=OLAP
-- duplicate KEY(`dt`, `user_id`, platform, device_id)
-- COMMENT "用户登录设备信息表"
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(`dt`, `user_id`) BUCKETS 1
-- PROPERTIES (
-- "compression" = "ZSTD",
-- "enable_persistent_index" = "false",
-- "fast_schema_evolution" = "true",
-- "replicated_storage" = "true"
-- );

insert overwrite ads.ads_bi_user_login_device_1d partition(dt='${date_var}')
with user_login as (
    select user_id,platform,device_id,device_model,server_time as login_time
    from dwd.dwd_flow_app_event_all_view
    where dt = '${date_var}' and event_name = 'app_start'
)
select '${date_var}',user_id,platform,device_id,device_model,login_time,now()
from user_login;