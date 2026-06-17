-- CREATE TABLE ads.ads_bi_user_login_device_td (
--  `dt` date NOT NULL COMMENT '日期，分区字段',
--  `user_id` bigint NOT NULL COMMENT '用户id',
--  platform int COMMENT '平台 1-安卓 2-ios',
--  `device_id` string COMMENT '设备id',
--  `device_model` string COMMENT '设备型号',
--  first_login_time datetime COMMENT '首次登录时间',
--  last_login_time datetime COMMENT '最后登录时间',
--  login_count int COMMENT '登录次数',
--  `etl_tm` datetime COMMENT '清洗时间'
-- ) ENGINE=OLAP
-- duplicate KEY(`dt`, `user_id`, platform, device_id)
-- COMMENT "用户登录设备信息汇总表"
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(`dt`, `user_id`) BUCKETS 1
-- PROPERTIES (
-- "compression" = "ZSTD",
-- "enable_persistent_index" = "false",
-- "fast_schema_evolution" = "true",
-- "replicated_storage" = "true"
-- );

insert overwrite ads.ads_bi_user_login_device_td partition(dt='${date_var}')
select '${date_var}',user_id,platform,device_id,device_model,first_login_time,last_login_time,login_count,now()
from (
select user_id,platform,device_id,device_model,min(first_login_time) as first_login_time,max(last_login_time) as last_login_time,sum(login_count) as login_count
from (
     select user_id,platform,device_id,device_model,login_time as first_login_time,login_time as last_login_time,1 as login_count from ads.ads_bi_user_login_device_1d where dt = '${date_var}'
     union all
     select user_id,platform,device_id,device_model,first_login_time,last_login_time,login_count from ads.ads_bi_user_login_device_td where dt = date_sub('${date_var}',interval 1 day )
 ) a group by 1,2,3,4) a;