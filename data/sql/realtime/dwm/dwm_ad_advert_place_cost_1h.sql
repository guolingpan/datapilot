insert overwrite  dwm.dwm_ad_advert_place_cost_1h partition(dt='${date_var}')  
with  rate as  (
 select  dt , 
campaign_id ,
-- utm_source,
count(distinct if(platform=2,user_id,null))/count(distinct if(platform in(1,2) ,user_id,null)) ios_rate,
count(distinct if(platform=1,user_id,null))/count(distinct if(platform in(1,2) ,user_id,null)) Android_rate
from 
dwd.dwd_ad_bs_ad_match_view
where dt='${date_var}' -- and dt<=date_add('${date_var}',interval 1 day ) -- and month(create_time)=month('${date_var}')
 --   and campaign_id =120214391389520618
  and is_valid_report_v3 = 1 
  and campaign_id is not null  and campaign_id !=''
group by  1,2 
order by 1 
) 

select 
a.dt,a.hours,a.campaign_id,a.country_code,a.platform,
b.campaign_name,b.channel,b.invest,b.optimizer,b.short_play_id,b.short_play_code,b.account_id,
a.cost_amt,
a.cost_net_amt,
a.impress_cnt,

a.click_cnt,
a.lst_update_time,
now() as etl_tm
from (
-- --------android 的部分数据 --------- 
select 
 a.dt ,
 a.hours,
a.campaign_id ,
ifnull(a.country_code ,'') as country_code,
if(c.android_rate is not null ,1,-1) as platform , -- 1：匹配到的android   -1:位匹配到的android
sum(a.spend*ifnull(c.android_rate,0.5))  as cost_amt , -- 投放费用
sum(a.spend*ifnull(c.android_rate,0.5))  as cost_net_amt , -- 净投放费用（净消耗）
sum(a.impressions*ifnull(c.android_rate,0.5)) as impress_cnt, -- 展示数

sum(a.clicks*ifnull(c.android_rate,0.5)) as click_cnt , -- 点击数
max(a.update_time) lst_update_time 
from dwd.dwd_ad_mg_ad_daily_report_hourly_view  a -- 投放费用表
left join 
rate c  --  区分终端的投放费用 
on   a.campaign_id =c.campaign_id  and  a.dt=c.dt
where 
a.dt='${date_var}' -- and  a.dt<=date_add('${date_var}',interval 1 day ) -- and month(a.dt)=month('${date_var}')
and a.campaign_id is not null and a.campaign_id!=''
group by 1,2,3,4 ,5 
union  all 
-- --------ios 的部分数据 --------- 
select 
 a.dt ,
 a.hours,
a.campaign_id ,
ifnull(a.country_code ,'') as country_code,
if(c.ios_rate  is not null ,2,-2) as platform , -- 2：匹配到的 ios   -12:位匹配到的 ios 
sum(a.spend*ifnull(c.ios_rate,0.5))  as cost_amt , -- 投放费用
sum(a.spend*ifnull(c.ios_rate,0.5))  as cost_net_amt , -- 净投放费用（净消耗）
sum(a.impressions*ifnull(c.ios_rate,0.5)) as impress_cnt, -- 展示数

sum(a.clicks*ifnull(c.ios_rate,0.5)) as click_cnt , -- 点击数
max(a.update_time) lst_update_time
from dwd.dwd_ad_mg_ad_daily_report_hourly_view  a -- 投放费用表 
left join 
rate c  --  区分终端的投放费用 
on   a.campaign_id =c.campaign_id  and  a.dt=c.dt
where 
a.dt='${date_var}' -- and  a.dt<=date_add('${date_var}',interval 1 day ) --  and month(a.dt)=month('${date_var}')
and a.campaign_id is not null and a.campaign_id!=''
group by 1,2,3,4 ,5 
)  a 
 left join 
     --  与投放维表的关系
 dim.dim_mg_campaign_info_view b 
 on a.campaign_id =b.campaign_id 


/*

CREATE TABLE dwm.`dwm_ad_advert_place_cost_1h` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  hours int(11) not null COMMENT "小时",
  `campaign_id` varchar(65533) NULL DEFAULT "" COMMENT "推广系列Id",
  `country_code` varchar(65533) NULL COMMENT "投放国家",
  `platform` int(11) NULL COMMENT "1：匹配到的android   -1:未匹配到的android，2：匹配到的ios  -2:未匹配到的ios ",
  `campaign_name` varchar(65533) NULL DEFAULT "" COMMENT "推广系列名称",
  `channel` varchar(65533) NULL DEFAULT "" COMMENT "推广渠道",
  `invest` varchar(65533) NULL DEFAULT "" COMMENT "推广方式",
  `optimizer` varchar(65533) NULL DEFAULT "" COMMENT "优化师",
  `short_play_id` int(11) NULL COMMENT "推广剧id",
  `short_play_code` int(11) NULL COMMENT "推广剧code",
  `account_id` varchar(65533) NULL DEFAULT "" COMMENT "广告账号ID",
  `cost_amt` decimal(20, 6) NULL COMMENT "投放费用",
  `cost_net_amt` decimal(20, 6) NULL COMMENT "净投放费用（扣除返点的钱）",
  `impress_cnt` decimal(20, 6) NULL COMMENT "展示次数",
  `click_cnt` decimal(20, 6) NULL COMMENT "点击数",
  `lst_update_time` datetime NULL COMMENT "更新时间",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP 
DUPLICATE KEY(`dt`,hours, `campaign_id`)
COMMENT "广告域 ， 广告推广费用小时轻度汇总表（按小时累计统计0至当前小时的数据）"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`hours`,`campaign_id`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3",
"storage_medium" = "SSD"
);





-- -----------初始化数据 -------------------------

insert overwrite  dwm.dwm_ad_advert_place_cost_1h  
with  rate as  (
 select  dt , 
campaign_id ,
-- utm_source,
count(distinct if(platform=2,user_id,null))/count(distinct if(platform in(1,2) ,user_id,null)) ios_rate,
count(distinct if(platform=1,user_id,null))/count(distinct if(platform in(1,2) ,user_id,null)) Android_rate
from 
dwd.dwd_ad_bs_ad_match_view
where dt>='${date_var}'  
 --   and campaign_id =120214391389520618
  and is_valid_report_v3 = 1 
  and campaign_id is not null  and campaign_id !=''
group by  1,2 
order by 1 
) 

select 
a.dt,a.hours,a.campaign_id,a.country_code,a.platform,
b.campaign_name,b.channel,b.invest,b.optimizer,b.short_play_id,b.short_play_code,b.account_id,
a.cost_amt,
a.cost_net_amt,
a.impress_cnt,

a.click_cnt,
a.lst_update_time,
now() as etl_tm
from (
-- --------android 的部分数据 --------- 
select 
 a.dt ,
 a.hours,
a.campaign_id ,
ifnull(a.country_code ,'') as country_code,
if(c.android_rate is not null ,1,-1) as platform , -- 1：匹配到的android   -1:位匹配到的android
sum(a.spend*ifnull(c.android_rate,0.5))  as cost_amt , -- 投放费用
sum(a.spend*ifnull(c.android_rate,0.5))  as cost_net_amt , -- 净投放费用（净消耗）
sum(a.impressions*ifnull(c.android_rate,0.5)) as impress_cnt, -- 展示数

sum(a.clicks*ifnull(c.android_rate,0.5)) as click_cnt , -- 点击数
max(a.update_time) lst_update_time 
from dwd.dwd_ad_mg_ad_daily_report_hourly_view  a -- 投放费用表
left join 
rate c  --  区分终端的投放费用 
on   a.campaign_id =c.campaign_id  and  a.dt=c.dt
where 
a.dt>='${date_var}' 
and a.campaign_id is not null and a.campaign_id!=''
group by 1,2,3,4 ,5 
union  all 
-- --------ios 的部分数据 --------- 
select 
 a.dt ,
 a.hours,
a.campaign_id ,
ifnull(a.country_code ,'') as country_code,
if(c.ios_rate  is not null ,2,-2) as platform , -- 2：匹配到的 ios   -12:位匹配到的 ios 
sum(a.spend*ifnull(c.ios_rate,0.5))  as cost_amt , -- 投放费用
sum(a.spend*ifnull(c.ios_rate,0.5))  as cost_net_amt , -- 净投放费用（净消耗）
sum(a.impressions*ifnull(c.ios_rate,0.5)) as impress_cnt, -- 展示数

sum(a.clicks*ifnull(c.ios_rate,0.5)) as click_cnt , -- 点击数
max(a.update_time) lst_update_time
from dwd.dwd_ad_mg_ad_daily_report_hourly_view  a -- 投放费用表 
left join 
rate c  --  区分终端的投放费用 
on   a.campaign_id =c.campaign_id  and  a.dt=c.dt
where 
a.dt>='${date_var}'  
and a.campaign_id is not null and a.campaign_id!=''
group by 1,2,3,4 ,5 
)  a 
 left join 
     --  与投放维表的关系
 dim.dim_mg_campaign_info_view b 
 on a.campaign_id =b.campaign_id 
 
*/