 insert overwrite table ads.`ads_bi_short_play_base_data_td`	 partition(dt='${date_var}')  
select  user_type ,--  归因类型
 platform,
country_code,
short_play_code, --   归因剧 
short_play_name,
language_code            ,
language_name            ,
total_episodes           ,
release_time             ,
short_play_name_alias    ,
short_play_type        ,
class_id                 ,
sub_class_id             ,
class_name               ,
sub_class_name           ,
content_type   ,
sum(iap_amt),   -- 内购
sum(sub_amt),   -- 订阅
sum(ad_amt),    -- 广告
sum(total_amt), --  总收入
sum(cost_amt),
now() as etl_tm
from (
select   
user_type ,--  归因类型
 platform,
country_code,
short_play_code, --   归因剧 
short_play_name,
language_code            ,
language_name            ,
total_episodes           ,
release_time             ,
short_play_name_alias    ,
short_play_type        ,
class_id                 ,
sub_class_id             ,
class_name               ,
sub_class_name           ,
content_type   , 
iap_amt,   -- 内购
sub_amt,   -- 订阅
ad_amt,    -- 广告
total_amt, --  总收入
cost_amt
from 
ads.`ads_bi_short_play_base_data_1d` a 
where dt='${date_var}'
union all 
select   
user_type ,--  归因类型
 platform,
country_code,
short_play_code, --   归因剧 
short_play_name,
language_code            ,
language_name            ,
total_episodes           ,
release_time             ,
short_play_name_alias    ,
short_play_type        ,
class_id                 ,
sub_class_id             ,
class_name               ,
sub_class_name           ,
content_type   , 
iap_amt,   -- 内购
sub_amt,   -- 订阅
ad_amt,    -- 广告
total_amt, --  总收入
cost_amt
from ads.`ads_bi_short_play_base_data_td`  b 
where dt= date_sub('${date_var}',1)
) v 
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16

/*

CREATE TABLE ads.`ads_bi_short_play_base_data_td` (

user_type int comment '1：归因用户,2:自然用户',
`platform` string  COMMENT "手机系统（android，ios)",
country_code varchar(65533)  COMMENT "国家代码",
short_play_code int comment '短剧Id', --   归因剧 
short_play_name varchar(65533)  COMMENT "短剧名称",
language_code    varchar(65533)  COMMENT "短剧语言",        
language_name     varchar(65533)  COMMENT "短剧语言中文",       
total_episodes int comment'  总集数'          ,                      
release_time    string comment'  发布时间-上架' ,
short_play_name_alias      string comment'  短剧名称（别名）' ,
short_play_type    int  comment '短剧类型 1-自制剧 2-解说剧 3-配音翻译剧 ,4-字幕翻译剧，5-版权剧,6-测试剧，7-AI翻译剧，8-自制翻译剧'      ,
class_id        string comment' 一级分类id   '        ,
sub_class_id               string comment' 二级分类id   '   ,     
class_name                 string comment' 一级分类名   '   ,     
sub_class_name             string comment' 二级分类名   '   ,     
content_type           int comment'内容类型 1-女频，2-男频，3-全频'  , 
iap_amt  decimal(20,6) comment '内购',
sub_amt decimal(20,6) comment '订阅' ,  -- 
ad_amt decimal(20,6) comment '广告' , 
total_amt decimal(20,6) comment '总收入' , 
cost_amt  decimal(20,6) comment '投放消耗',
etl_tm string comment '清洗时间'
) 
COMMENT "短剧收入消耗表-历史累计"
PARTITIONED BY (
  `dt` string COMMENT '事件时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet




 CREATE TABLE `ads_bi_short_play_base_data_td` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_type` int(11) NULL COMMENT "1：归因用户,2:自然用户",
  `platform` varchar(65533) NULL COMMENT "手机系统（android，ios)",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `short_play_code` int(11) NULL COMMENT "短剧Id",
  `short_play_name` varchar(65533) NULL COMMENT "短剧名称",
  `language_code` varchar(65533) NULL COMMENT "短剧语言",
  `language_name` varchar(65533) NULL COMMENT "短剧语言中文",
  `total_episodes` int(11) NULL COMMENT "  总集数",
  `release_time` datetime NULL COMMENT "  发布时间-上架",
  `short_play_name_alias` varchar(65533) NULL COMMENT "  短剧名称（别名）",
  `short_play_type` int(11) NULL COMMENT "短剧类型 1-自制剧 2-解说剧 3-配音翻译剧 ,4-字幕翻译剧，5-版权剧,6-测试剧，7-AI翻译剧，8-自制翻译剧",
  `class_id` varchar(65533) NULL COMMENT " 一级分类id   ",
  `sub_class_id` varchar(65533) NULL COMMENT " 二级分类id   ",
  `class_name` varchar(65533) NULL COMMENT " 一级分类名   ",
  `sub_class_name` varchar(65533) NULL COMMENT " 二级分类名   ",
  `content_type` int(11) NULL COMMENT "内容类型 1-女频，2-男频，3-全频",
  `iap_amt` decimal(20, 6) NULL COMMENT "内购",
  `sub_amt` decimal(20, 6) NULL COMMENT "订阅",
  `ad_amt` decimal(20, 6) NULL COMMENT "广告",
  `total_amt` decimal(20, 6) NULL COMMENT "总收入",
  `cost_amt` decimal(20, 6) NULL COMMENT "投放消耗",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
DUPLICATE KEY(`dt`, `user_type`, `platform`, `country_code`, `short_play_code`)
COMMENT "短剧收入消耗表-历史累计"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_type`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
*/