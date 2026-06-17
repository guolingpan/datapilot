

 insert overwrite dws.`dws_ad_advert_place_cost_td` partition(${common_var}) 
 select 
 '${date_var}' as dt ,
 account_id,country_code,platform,channel,invest,optimizer,short_play_id,short_play_code
,sum(cost_amt)  cost_amt
,sum(cost_net_amt) cost_net_amt
,sum(impress_cnt) impress_cnt
,sum(gross_impress_cnt) gross_impress_cnt
,sum(click_cnt) click_cnt
 ,now() as etl_tm 
 from (
 --  昨天的数据 -- 
select account_id,country_code,platform,channel,invest,optimizer,short_play_id,short_play_code
,sum(cost_amt)  cost_amt
,sum(cost_net_amt) cost_net_amt
,sum(impress_cnt) impress_cnt
,sum(gross_impress_cnt) gross_impress_cnt
,sum(click_cnt) click_cnt
from dwm.dwm_ad_advert_place_cost_1d 
where dt='${date_var}'
group by 1,2,3,4,5,6,7,8
union all 
--  前天累计好的历史数据 --- 
 select account_id,country_code,platform,channel,invest,optimizer,short_play_id,short_play_code,
 cost_amt,
 cost_net_amt,
 impress_cnt,
 gross_impress_cnt,
 click_cnt
from  dws.`dws_ad_advert_place_cost_td` 
where dt=date_add('${date_var}',-1)
) a 
group by 1,2,3,4,5,6,7,8,9 ;

/*

-- ------------初始化数据脚本 ---------------------
 insert overwrite dws.`dws_ad_advert_place_cost_td` partition(p20250522) 
 select   
 '2025-05-22' as dt ,
 --  昨天的数据 -- 
  account_id,country_code,platform,channel,invest,optimizer,short_play_id,short_play_code
,sum(cost_amt)  cost_amt
,sum(cost_net_amt) cost_net_amt
,sum(impress_cnt) impress_cnt
,sum(gross_impress_cnt) gross_impress_cnt
,sum(click_cnt) click_cnt
 ,now() as etl_tm 
from dwm.dwm_ad_advert_place_cost_1d 
where dt<='2025-05-22'
group by 1,2,3,4,5,6,7,8,9 ;
 
*/
/* 建表语句  动态分区
CREATE TABLE dws.`dws_ad_advert_place_cost_td` (
  `dt` date NOT NULL COMMENT "统计日期",
  `account_id` varchar(65533) NULL DEFAULT "" COMMENT "广告账号ID",
  `country_code` varchar(65533) NULL COMMENT "投放国家",
  `platform` int(11) NULL COMMENT "1：匹配到的android   -1:未匹配到的android，2：匹配到的ios  -2:未匹配到的ios ",
  `channel` varchar(65533) NULL DEFAULT "" COMMENT "推广渠道",
  `invest` varchar(65533) NULL DEFAULT "" COMMENT "推广方式",
  `optimizer` varchar(65533) NULL DEFAULT "" COMMENT "优化师",
  `short_play_id` int(11) NULL COMMENT "推广剧id",
  `short_play_code` int(11) NULL COMMENT "推广剧code",
  `cost_amt` decimal(20, 6) NULL COMMENT "投放费用",
  `cost_net_amt` decimal(20, 6) NULL COMMENT "净投放费用（扣除返点的钱）",
  `impress_cnt` decimal(20, 6) NULL COMMENT "展示次数",
  `gross_impress_cnt` decimal(20, 6) NULL COMMENT "总展示次数",
  `click_cnt` decimal(20, 6) NULL COMMENT "点击数",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
DUPLICATE KEY(`dt`, `account_id`, `country_code`)
COMMENT "广告推广费用累计表"
PARTITION BY RANGE(dt)
(START ("2025-05-20") END ("2025-05-30") EVERY (INTERVAL 1 day))
DISTRIBUTED BY HASH(`account_id`) BUCKETS 1 
PROPERTIES (
"replication_num" = "3",
"dynamic_partition.enable" = "true",
"dynamic_partition.time_unit" = "day",
"dynamic_partition.time_zone" = "Asia/Shanghai",
"dynamic_partition.start" = "-15",
"dynamic_partition.end" = "3",
"dynamic_partition.prefix" = "p",
"dynamic_partition.buckets" = "1",
"dynamic_partition.history_partition_num" = "0",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "true",
"compression" = "ZSTD",
"storage_medium" = "SSD",
"fast_schema_evolution" = "true"
);

*/




