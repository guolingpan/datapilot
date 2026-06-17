
 

insert overwrite   ads.`ads_bi_short_play_base_data_1d`	 partition(dt='${date_var}') 
select dt, user_type, platform, country_code, a.short_play_code, channel, short_play_name, language_code, language_name, total_episodes,
 release_time, short_play_name_alias, short_play_type, class_id, sub_class_id, class_name, sub_class_name, content_type,
b.label_name,
b.lock_begin,
 iap_amt,
 sub_amt, ad_amt, new_user_amt, total_amt, cost_amt, etl_tm 
 from ads.ads_wide_short_play_base_data_1d a 
 left join 
 ( select a.short_play_code,a.label_name,max(lock_begin) as lock_begin from dim.dim_short_play_id_info a 
 left join 
 dim.dim_short_play_config_view  b 
 on a.short_play_id=b.short_play_id
 group by 1 ,2) b 
 on a.short_play_code=b.short_play_code
  where dt='${date_var}'
  

 

/*

 sr建表
 
 alter table  ads.`ads_bi_short_play_base_data_1d` add column channel varchar(65533) comment '媒体值' after short_play_code 

 
 CREATE TABLE ads.`ads_bi_short_play_base_data_1d` (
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
COMMENT "短剧收入消耗表-按天"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_type`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
 
 
 
 CREATE view ads.`ads_bi_short_play_base_data_1d_view` (
  `dt`   COMMENT "日期(事件时间）",
  `user_type` COMMENT "1：归因用户,2:非归因用户（自然用户）",
    channel comment '媒体平台',
  `country_code`  COMMENT "国家代码",
 `short_play_code`   COMMENT "短剧Id",
  `short_play_name`   COMMENT "短剧名称",
    `short_play_name_alias`   COMMENT "  短剧名称（别名）",
  `language_code`   COMMENT "短剧语言",
 -- `language_name` varchar(65533) NULL COMMENT "短剧语言中文",
  `total_episodes`  COMMENT "  总集数",
  `release_time`   COMMENT "  发布时间-上架",
`short_play_type`   COMMENT "短剧类型 1-自制剧 2-解说剧 3-配音翻译剧 ,4-字幕翻译剧，5-版权剧,6-测试剧，7-AI翻译剧，8-自制翻译剧",
  `content_type`  COMMENT "内容类型 1-女频，2-男频，3-全频",
  `iap_amt`  COMMENT "内购",
  `sub_amt`  COMMENT "订阅",
  `ad_amt`   COMMENT "广告",
  `total_amt` COMMENT "总收入",
  `cost_amt`  COMMENT "投放消耗"
  ) as 
  select dt,user_type,channel,country_code,short_play_code,
  short_play_name,short_play_name_alias,language_code,total_episodes,
  release_time,short_play_type,content_type,iap_amt,sub_amt,ad_amt,
  total_amt,cost_amt
  from ads.`ads_bi_short_play_base_data_1d`
 
*/

  
  /*  v2的逻辑
  
  insert overwrite   ads.`ads_bi_short_play_base_data_1d`	 partition(dt='${date_var}')  
with all_user as  (
select dt,user_id, channel,is_ad_user,rank_1,last_dt,next_dt ,platform,country_code ,
short_play_code
from (
     SELECT dt ,
     match_id,user_id as nature_user, 
      COALESCE ( match_id , user_id) user_id,
	   ifnull(platform,'') as platform,  -- 优先来源账户表，然后是ad_match表
	 ifnull( upper(country_code),'')  as country_code, -- 优先来源账户表，然后是ad_match表
      ifnull(short_play_code,'') as short_play_code,
	    ifnull(channel,'') as channel,
      if(match_id is not null ,1,0) as is_ad_user, --  1：归因，0：自然
	  ROW_NUMBER()over(partition by  COALESCE ( match_id , user_id) order by  dt ) as rank_1,
    COALESCE(lag(dt)over(partition by  COALESCE ( match_id , user_id)  order by dt ),'2025-04-19') as last_dt,
    COALESCE(lead(dt)over(partition by  COALESCE ( match_id , user_id)  order by dt ) ,'9999-01-01')as next_dt
    FROM ads.ads_wide_user_create_v3_1d
    WHERE dt <='${date_var}' --  and( user_id in(10452500 ,10008758)or  match_id in(10452500,10008758))
    order by dt ,4
   --   AND short_play_code IN (   '107118','100922','111887','120617'  )
)  v where rank_1<=2
 )
   ,
   
     -- -----------------------收入数据 --------------------------
total_amt as  (

 SELECT    -- 2）内购收入
       dt   ,
      user_id,
	  short_play_id,
      SUM(pay_amt) AS iap_amt,
	  0 as sub_amt,
	  0 ad_amt
FROM dwm.dwm_trade_user_order_1d
 WHERE dt = '${date_var}'
      AND order_status IN (2,5)
    GROUP BY 1,2,3
	union all 
	-- 3）订阅收入
 SELECT    
 dt,user_id,short_play_id,0,
      SUM(pay_amt) AS sub_amt,0
    FROM dwm.dwm_trade_user_subscribe_1d
 WHERE dt = '${date_var}'
      AND status IN (1,2,5)
    GROUP BY 1 ,2,3
	union all 
	 -- 4）广告收入
SELECT   
     a.dt, a.user_id,c.short_play_id,0,0,a.ad_amt 
from (
select  ad.dt,ad.user_id ,ad.short_play_code,
-- sum(if(fix.rate is null,ad.ecpm,ad.ecpm * fix.rate))
 sum(ifnull(ad.ecpm * fix.rate,ad.ecpm)) as ad_amt --  当日广告收入
    from (
 select     dt,user_id,ad_unit_id,country_code,ecpm,short_play_code 
           from  dwm.dwm_ad_user_ad_revenue_1d
           where dt = '${date_var}' and ecpm > 0
                ) ad
               left join dim.dim_admob_amt_fix_rate_info fix
on  ad.dt = fix.dt and  ifnull(ad.country_code,'') = ifnull(fix.country_code,'') and ifnull(ad.ad_unit_id,'') = ifnull(fix.ad_unit,'')
and fix.dt= '${date_var}'
group by  1,2,3
)  a left join 
dim.dim_short_play_id_info c 
on a.short_play_code=c.short_play_code
	)
   
   
 
select 
       a.dt ,
	  a.user_type ,--  归因类型
	 
	case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
	ifnull(a.country_code,'other') country_code,
      cast(a.short_play_code as int), --   归因剧 
	   a.channel, -- 媒体值
c.short_play_name,
c.fst_language_code            ,
c.fst_language_name            ,
cast(c.total_episodes as int)          ,
c.release_time             ,
c.short_play_name_alias    ,
cast(c.short_play_type as int)       ,
c.class_id                 ,
c.sub_class_id             ,
c.class_name               ,
c.sub_class_name           ,
cast(c.content_type as int)            , 
 a.iap_amt,   -- 内购
 a.sub_amt,   -- 订阅
 a.ad_amt,    -- 广告
COALESCE(a.iap_amt, 0)  + COALESCE(a.sub_amt, 0)  + COALESCE(a.ad_amt,  0)  AS total_amt,  --  总收入
a.cost_amt,
now() as etl_tm
from ( 
      --   算自然用户的----  
select a.dt,
    a.user_type ,
	'' as channel,
   c.short_play_code, a.platform, a.country_code,
   a.iap_amt,
   a.sub_amt,
   a.ad_amt,
  0 as cost_amt   
from (  
   select a.dt,
   2 as   user_type ,
   a.short_play_id, b.platform, b.country_code,
   a.iap_amt,
   a.sub_amt,
   a.ad_amt
from (
   select dt ,user_id,short_play_id,  
   SUM(iap_amt) AS iap_amt,
   sum(sub_amt) as  sub_amt,
      sum(ad_amt) as  ad_amt
	  from  total_amt a 
	  group by 1,2,3  )  a 
     inner join 
all_user b 
on a.user_id=b.user_id and  b.is_ad_user=0 and  a.dt>=b.dt and a.dt<b.next_dt 
)  a 
left join 
dim.dim_short_play_id_info c 
on a.short_play_id=c.short_play_id

union all 
-- -------------算归因用户的---------------------
select 
COALESCE(ad.dt,ca.dt) dt ,
1 as user_type,
COALESCE(ad.channel,ca.channel) channel,
COALESCE(ad.short_play_code,ca.short_play_code) short_play_code,
COALESCE(ad.platform,ca.platform) platform,
COALESCE(ad.country_code,ca.country_code) country_code,

sum(ad.iap_amt) as iap_amt,sum(ad.sub_amt) as sub_amt,sum(ad.ad_amt)  as ad_amt,
sum(ca.cost_amt) as cost_amt
from (
  select a.dt,
   b.channel,
   b.short_play_code, b.platform, b.country_code,
   sum(a.iap_amt) iap_amt,
   sum(a.sub_amt) sub_amt,
   sum(a.ad_amt) ad_amt
   from 
   (
  select dt ,user_id,  
   SUM(iap_amt) AS iap_amt,
   sum(sub_amt) as  sub_amt,
      sum(ad_amt) as  ad_amt
	  from  total_amt a
	  group by 1,2
	  )  a 
     inner join 
     ( --   关联归因用户信息 ------------
     select dt,user_id,channel,short_play_code,next_dt,platform,country_code from 
(
select  dt,user_id,channel,short_play_code,next_dt,platform,country_code,row_number()over(partition by user_id order by dt) rk 
 from all_user a where  is_ad_user=1 
 ) a where rk=1 
 ) b 
on a.user_id=b.user_id  and a.dt>=b.dt 
group by 1,2,3,4,5
  ) ad 
  full join 
	--  投放消耗
(select dt,
 if(platform in (-1,1),1,2) as platform,
 ifnull(channel,'') as  channel,
 ifnull(country_code,'') country_code,
ifnull(short_play_code,'') short_play_code
,sum(cost_amt) cost_amt from dwm.dwm_ad_advert_place_cost_1d  
where dt='${date_var}'
group by 1,2,3,4,5
)  ca 
 on ad.dt=ca.dt   and ad.platform=ca.platform and ad.country_code=ca.country_code  and ad.short_play_code=ca.short_play_code and ad.channel=ca.channel
group by 1,2,3,4,5,6

	) a 
left join 
dim.dim_short_play_id_info c 
on a.short_play_code=c.short_play_code

*/

 


/*









-- v3逻辑的--------------
  insert overwrite   ads.`ads_bi_short_play_base_data_1d`	 partition(dt='${date_var}')  
with all_user as  (
select dt,user_id, channel,is_ad_user,rank_1,last_dt,next_dt ,platform,country_code ,
short_play_code
from (
     SELECT dt ,
     match_id,user_id as nature_user, 
      COALESCE ( match_id , user_id) user_id,
	   ifnull(platform,'') as platform,  -- 优先来源账户表，然后是ad_match表
	 ifnull( upper(country_code),'')  as country_code, -- 优先来源账户表，然后是ad_match表
      ifnull(short_play_code,'') as short_play_code,
	    ifnull(channel,'') as channel,
      if(match_id is not null ,1,0) as is_ad_user, --  1：归因，0：自然
	  ROW_NUMBER()over(partition by  COALESCE ( match_id , user_id) order by  dt ) as rank_1,
    COALESCE(lag(dt)over(partition by  COALESCE ( match_id , user_id)  order by dt ),'2025-04-19') as last_dt,
    COALESCE(lead(dt)over(partition by  COALESCE ( match_id , user_id)  order by dt ) ,'9999-01-01')as next_dt
    FROM ads.ads_wide_user_create_v3_1d
    WHERE dt <='${date_var}' --  and( user_id in(10452500 ,10008758)or  match_id in(10452500,10008758))
    order by dt ,4
   --   AND short_play_code IN (   '107118','100922','111887','120617'  )
)  v -- where rank_1<=2
 )
   ,
   
     -- -----------------------收入数据 --------------------------
total_amt as  (

 SELECT    -- 2）内购收入
       dt   ,
      user_id,
	  short_play_id,
      SUM(pay_amt) AS iap_amt,
	  0 as sub_amt,
	  0 ad_amt
FROM dwm.dwm_trade_user_order_1d
 WHERE dt = '${date_var}'
      AND order_status IN (2,5)
    GROUP BY 1,2,3
	union all 
	-- 3）订阅收入
 SELECT    
 dt,user_id,short_play_id,0,
      SUM(pay_amt) AS sub_amt,0
    FROM dwm.dwm_trade_user_subscribe_1d
 WHERE dt = '${date_var}'
      AND status IN (1,2,5)
    GROUP BY 1 ,2,3
	union all 
	 -- 4）广告收入
SELECT   
     a.dt, a.user_id,c.short_play_id,0,0,a.ad_amt 
from (
select  ad.dt,ad.user_id ,ad.short_play_code,
-- sum(if(fix.rate is null,ad.ecpm,ad.ecpm * fix.rate))
 sum(ifnull(ad.ecpm * fix.rate,ad.ecpm)) as ad_amt --  当日广告收入
    from (
 select     dt,user_id,ad_unit_id,country_code,ecpm,short_play_code 
           from  dwm.dwm_ad_user_ad_revenue_1d
           where dt = '${date_var}' and ecpm > 0
                ) ad
               left join dim.dim_admob_amt_fix_rate_info fix
on  ad.dt = fix.dt and  ifnull(ad.country_code,'') = ifnull(fix.country_code,'') and ifnull(ad.ad_unit_id,'') = ifnull(fix.ad_unit,'')
and fix.dt= '${date_var}'
group by  1,2,3
)  a left join 
dim.dim_short_play_id_info c 
on a.short_play_code=c.short_play_code
	)
   
   
 
select 
       a.dt ,
	  a.user_type ,--  归因类型
	 
	case when a.platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
	ifnull(a.country_code,'other') country_code,
      cast(a.short_play_code as int), --   归因剧 
	   a.channel, -- 媒体值
c.short_play_name,
c.fst_language_code            ,
c.fst_language_name            ,
cast(c.total_episodes as int)          ,
c.release_time             ,
c.short_play_name_alias    ,
cast(c.short_play_type as int)       ,
c.class_id                 ,
c.sub_class_id             ,
c.class_name               ,
c.sub_class_name           ,
cast(c.content_type as int)            , 
 a.iap_amt,   -- 内购
 a.sub_amt,   -- 订阅
 a.ad_amt,    -- 广告
COALESCE(a.iap_amt, 0)  + COALESCE(a.sub_amt, 0)  + COALESCE(a.ad_amt,  0)  AS total_amt,  --  总收入
a.cost_amt,
now() as etl_tm
from ( 
      --   算自然用户的----  
select a.dt,
    a.user_type ,
	'' as channel,
   c.short_play_code, a.platform, a.country_code,
   a.iap_amt,
   a.sub_amt,
   a.ad_amt,
  0 as cost_amt   
from (  
   select a.dt,
   2 as   user_type ,
   a.short_play_id, b.platform, b.country_code,
   a.iap_amt,
   a.sub_amt,
   a.ad_amt
from (
   select dt ,user_id,short_play_id,  
   SUM(iap_amt) AS iap_amt,
   sum(sub_amt) as  sub_amt,
      sum(ad_amt) as  ad_amt
	  from  total_amt a 
	  group by 1,2,3  )  a 
     inner join 
all_user b 
on a.user_id=b.user_id and  b.is_ad_user=0 and  a.dt>=b.dt and a.dt<b.next_dt 
)  a 
left join 
dim.dim_short_play_id_info c 
on a.short_play_id=c.short_play_id

union all 
-- -------------算归因用户的---------------------
select 
COALESCE(ad.dt,ca.dt) dt ,
1 as user_type,
COALESCE(ad.channel,ca.channel) channel,
COALESCE(ad.short_play_code,ca.short_play_code) short_play_code,
COALESCE(ad.platform,ca.platform) platform,
COALESCE(ad.country_code,ca.country_code) country_code,

sum(ad.iap_amt) as iap_amt,sum(ad.sub_amt) as sub_amt,sum(ad.ad_amt)  as ad_amt,
sum(ca.cost_amt) as cost_amt
from (
  select a.dt,
   b.channel,
   b.short_play_code, b.platform, b.country_code,
   sum(a.iap_amt) iap_amt,
   sum(a.sub_amt) sub_amt,
   sum(a.ad_amt) ad_amt
   from 
   (
  select dt ,user_id,  
   SUM(iap_amt) AS iap_amt,
   sum(sub_amt) as  sub_amt,
      sum(ad_amt) as  ad_amt
	  from  total_amt a
	  group by 1,2
	  )  a 
     inner join 
     ( --   关联归因用户信息 ------------此处归因用户存在多次归因，一个用户一天一条数据
select  dt,user_id,channel,short_play_code,next_dt,platform,country_code -- ,row_number()over(partition by user_id order by dt) rk 
 from all_user a where  is_ad_user=1 
 ) b 
on a.user_id=b.user_id  and a.dt>=b.dt and a.dt<b.next_dt --  用户充值时间大于等于归因时间小于下一次归因时间
group by 1,2,3,4,5
  ) ad 
  full join 
	--  投放消耗
(select dt,
 if(platform in (-1,1),1,2) as platform,
 ifnull(channel,'') as  channel,
 ifnull(country_code,'') country_code,
ifnull(short_play_code,'') short_play_code
,sum(cost_amt) cost_amt from dwm.dwm_ad_advert_place_cost_1d  
where dt='${date_var}'
group by 1,2,3,4,5
)  ca 
 on ad.dt=ca.dt   and ad.platform=ca.platform and ad.country_code=ca.country_code  and ad.short_play_code=ca.short_play_code and ad.channel=ca.channel
group by 1,2,3,4,5,6

	) a 
left join 
dim.dim_short_play_id_info c 
on a.short_play_code=c.short_play_code


*/