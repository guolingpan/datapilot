 


-- module_type    埋点文档里没有
-- short_play_id  埋点文档里没有 
-- module_id    模块id
-- 
-- 
-- position_id  模块中剧位置id 

SET enable_spill = true;

SET spill_mode =    "force" ;

-- ------------------------------
set query_timeout = 900;

   insert overwrite dwm.`dwm_watch_user_reel_cut_1d_mid_mod0`   partition(dt='${date_var}',user_id_mod=0)   -- 表达式分区建表才支持 这种写法--- 
with reel_cut as (-- 要先去重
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
and a.event_name in ('reel_cut') 
and   pmod(user_id,2)=0 
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
 
)

select     a.dt,
   pmod(user_id,2) as user_id_mod,
           a.user_id,
		   a.event_id,
		   a.server_time,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           cast(parse_json(event_extra) -> 'reel_id' as int ) as short_play_code,
           cast(parse_json(event_extra) -> 'episode' as int ) as episode,
           cast(parse_json(event_extra) -> 'scene' as string) as scene,
           cast(parse_json(event_extra) -> 'type' as string) as type,
		   cast(parse_json(event_extra) -> 'ab_test_id'as string) as ab_test_id,
           cast(parse_json(event_extra) -> 'level_type' as string) as level_type,
		   cast(parse_json(event_extra) -> 'level' as string) as level_num,	   
		   cast(parse_json(event_extra) -> 'unlock_type' as string) as unlock_type,
           cast(parse_json(event_extra) -> 'lock_begin' as string) as lock_begin,
		   cast(parse_json(event_extra) -> 'seconds' as int) as seconds
    from reel_cut a   
 where cast(parse_json(event_extra) -> 'reel_id' as int ) >0  -- 过滤掉没有剧code的数据-------------
  ;


  



 /*
 drop  TABLE dwm.dwm_watch_user_reel_cut_1d_mid;

CREATE TABLE dwm.dwm_watch_user_reel_cut_1d_mid
(
    dt          date not null comment '日期(事件时间）',
    user_id          bigint(20) not null comment '用户code',
	event_id          varchar(65533) NOT NULL COMMENT "事件id",
	server_time         datetime NULL COMMENT "观看时间",
    platform        string comment '手机系统（android\ios)',
    os_version         string comment '手机具体的系统版本例如 ios17,ios18等',
    sys_language       string comment '系统语言',
    app_language       string comment '界面语言',
    country_code       string comment '国家代码',
    app_version        string comment 'app版本号',
    short_play_code    int(11)  comment "剧code",
    episode            int(11) comment"剧集（表示第几集）",
    scene              string comment"播放场景",
 
 
    type               string   comment "类型 正片：positive 预告片：trailer",
    ab_test_id         int(11) NULL COMMENT "AB实验ID（cms）",
    level_type         varchar(65533) NULL COMMENT "实验名",
    level_num          string NULL COMMENT "实验分组",
    
    unlock_type        string comment "解锁类型   1.全场免费看会员；2.限时折扣-购买全集  备注：1、同时存在两种解锁方式就都回传，格式1,2 ；2、两个类型都不属于就不传",
    lock_begin         string comment "该用户该剧的付费卡点集数，即从第X集开始收费。例如某剧该用户的卡点集数是8，那就是不管看哪一集都回传8",
    seconds           int(11) NULL COMMENT "观看时长(s)"
) ENGINE = OLAP 
PRIMARY KEY(`dt`, `user_id`, `event_id`)
COMMENT "用户观看剧集reel_cut 中间表"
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






