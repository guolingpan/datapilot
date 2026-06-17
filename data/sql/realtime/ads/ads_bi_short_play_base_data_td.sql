 insert overwrite  ads.`ads_bi_short_play_base_data_td`	 partition(dt='${date_var}')  
select  
'${date_var}' as dt ,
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
label_name,
lock_begin,
sum(iap_amt),   -- 内购
sum(sub_amt),   -- 订阅
sum(ad_amt),    -- 广告
sum(new_user_amt) ,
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
label_name,
lock_begin,
iap_amt,   -- 内购
sub_amt,   -- 订阅
ad_amt,    -- 广告
new_user_amt,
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
label_name,
lock_begin,
iap_amt,   -- 内购
sub_amt,   -- 订阅
ad_amt,    -- 广告
new_user_amt,
total_amt, --  总收入
cost_amt
from ads.`ads_bi_short_play_base_data_td`  b 
where dt= date_sub('${date_var}',1)
) v 
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19

/*


新增lock_begin 初始化数据脚本 从20260208开始的

 insert overwrite  ads.`ads_bi_short_play_base_data_td`	 partition(dt='2026-02-08')  
select  
'2026-02-08' as dt , 
user_type ,--  归因类型
 platform,
country_code,
a.short_play_code, --   归因剧 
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
a.label_name,
b.lock_begin,
iap_amt,   -- 内购
sub_amt,   -- 订阅
ad_amt,    -- 广告
new_user_amt,
total_amt, --  总收入
cost_amt,
now() as etl_tm
from ads.`ads_bi_short_play_base_data_td`  a 
left join 
 ( select a.short_play_code,a.label_name,max(lock_begin) as lock_begin from dim.dim_short_play_id_info a 
 left join 
 dim.dim_short_play_config_view  b 
 on a.short_play_id=b.short_play_id
 group by 1 ,2) b 
 on a.short_play_code=b.short_play_code
where dt= '2026-02-08'
 


 CREATE TABLE ads.`ads_bi_short_play_base_data_td` (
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
DISTRIBUTED BY HASH(`short_play_code`) BUCKETS 3
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
*/