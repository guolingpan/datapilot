/*
CREATE TABLE ads.ads_bi_core_indicators (
  `dt` date NOT NULL COMMENT "日期",
  `hours` int(11) NOT NULL COMMENT "小时",
  `id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT "自增id",
  `play_cnt` int(11) NULL COMMENT "播放次数，基于reel_play事件统计",
  etl_tm datetime comment '清洗时间'
) ENGINE=OLAP
PRIMARY KEY(`dt`, `hours`)
COMMENT "核心指标监控表"
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true"
);
*/

SET enable_spill = true;
SET spill_mode =    "auto" ;
set query_timeout = 900;

insert into ads.ads_bi_core_indicators (dt, hours, play_cnt, etl_tm)
with reel_play as (-- 要先去重
    select a.dt,
           a.event_id,a.event_name,a.user_id,
           a.server_time --  数据上报时间
    from dwd.dwd_flow_app_event_all_view  a
    where a.dt >= date_sub('${date_var}',interval 1 day ) and a.dt <= '${date_var}'
      and a.event_name = 'reel_play'
-- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
    qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc  ) =1

    )
select dt, hour(server_time) as hours, count(event_id) as play_cnt, now() as etl_tm
from reel_play where dt >= date_sub('${date_var}',interval 1 day ) and dt <= '${date_var}' group by dt, hour(server_time);