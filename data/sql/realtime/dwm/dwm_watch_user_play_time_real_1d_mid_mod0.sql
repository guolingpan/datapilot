



SET enable_spill = true;

SET spill_mode =    "auto" ;

-- ------------------------------
set query_timeout = 900;

   insert overwrite dwm.`dwm_watch_user_play_time_real_1d_mid_mod0`  partition(dt='${date_var}',user_id_mod=0)  -- 表达式分区建表才支持 这种写法---
with play_time_real as (-- 要先去重
   select a.dt,
       a.platform,
       a.user_id,
       a.event_id,
       a.os_version,
       a.sys_language,
       a.country_code,
       a.app_language,
       a.app_version,
       a.event_extra,
       a.server_time --  数据上报时间
 from dwd.dwd_flow_app_event_all_view  a
where a.dt='${date_var}'
and a.event_name in ('play_time_real')
and   pmod(user_id,2)=0
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc  ) =1

)


select     a.dt,
           pmod(user_id,2) as user_id_mod,
           a.user_id,
           a.event_id,
           a.server_time,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           round(get_json_object(event_extra,'$.seconds')) as seconds,
           get_json_object(event_extra,'$.reel_id') as short_play_code,
           get_json_object(event_extra,'$.episode') as episode,
           get_json_object(event_extra,'$.scene') as scene,

           get_json_object(event_extra,'$.from') as page_from,
           get_json_object(event_extra,'$.lock_begin') as lock_begin
    from play_time_real a
 where get_json_object(event_extra,'$.reel_id') >0  -- 过滤掉没有剧code的数据-------------
       and round(get_json_object(event_extra,'$.seconds'))>0
  ;






 /*

CREATE TABLE dwm.dwm_watch_user_play_time_real_1d_mid
(
    dt          date not null comment '日期(事件时间）',
    user_id          bigint(20) not null comment '用户id',
    event_id          varchar(65533) NOT NULL COMMENT "事件id",
    server_time         datetime NULL COMMENT "观看时间",
    platform        tinyint comment '手机系统（1:android,2:ios)',
    os_version         string comment '手机具体的系统版本例如 ios17,ios18等',
    sys_language       string comment '系统语言',
    app_language       string comment '界面语言',
    country_code       string comment '国家代码',
    app_version        string comment 'app版本号',
    seconds            int(11) comment '用户观看剧的时长；传上一个视频的观看时长，不足1s算1s',
    short_play_code    int(11) comment '传剧关联的id',
    episode            int(11) comment '传入当前剧集数',
    scene              string comment 'Feed流：shorts,沉浸页：immersion'
) ENGINE = OLAP
PRIMARY KEY(`dt`, `user_id`, `event_id`)
COMMENT "用户观看剧集play_time_real 中间表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(user_id) BUCKETS 3
PROPERTIES (
"compression" = "ZSTD",
"bloom_filter_columns" = "user_id",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"partition_live_number" = "5",
"enable_persistent_index" = "false"
);

*/
