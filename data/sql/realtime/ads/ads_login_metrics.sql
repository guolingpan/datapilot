/*CREATE TABLE ads.ads_login_metrics (
   `dt` date NOT NULL COMMENT '每天,如2015-07-02',
   `hours` int NOT NULL COMMENT '小时,如1就是0-1区间',
   platform int COMMENT '平台 1-安卓 2-ios',
   login_type int COMMENT '登录类型 10-google  20-facebook 80-apple',
   login_fail_count int COMMENT '登录失败次数',
   start_login_count int COMMENT '开始登录次数',
   `etl_tm` datetime COMMENT '清洗时间'
) ENGINE=OLAP
duplicate KEY(`dt`, `hours`)
COMMENT "用户登录指标数据表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `hours`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);*/

insert overwrite ads.ads_login_metrics partition(dt='${date_var}')
select '${date_var}' as dt, hour(server_time) as hours,platform,
case when get_json_object(event_extra,'$.type') = 'google' then 10 when get_json_object(event_extra,'$.type') = 'facebook' then 20 when get_json_object(event_extra,'$.type') = 'apple' then 80 else 0 end as login_type,
count(if(get_json_object(event_extra,'$.is_success')=0 and locate('cancel', lower(get_json_object(event_extra,'$.reason')))<1,user_id,null)) as login_fail_count,count(user_id) as start_login_count,now() etl_tm
from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name = 'account_login_result' group by 1,2,3,4