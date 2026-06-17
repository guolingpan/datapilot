-- ps ：此表只能在ds按升序日期进行补数重跑数据

with fst_app_language as (
    select dt, user_id, app_language
    from (
        select dt, user_id, app_language,
               row_number() over (partition by user_id order by fst_tm, app_language) as rn
        from dwm.dwm_user_wide_active_1d
        where dt = '${date_var}'
    ) a
    where rn=1
),ad_match_user as (
    select a.dt,a.campaign_id,b.app_language,a.user_id,
        count(1) over (partition by campaign_id) as unt
    from dwd.dwd_ad_bs_ad_match_view a
    left join fst_app_language b on a.dt = b.dt and a.user_id = b.user_id
    where a.dt = '${date_var}' and a.is_valid_report_v3 = 1
),lang_dis as ( -- 计算各语言的比例--------------
    select app_language,count(1) as language_count,sum(count(1)) over () as total_count
    from ad_match_user a
    where app_language is not null
    group by 1
),base_data as (
    select a.dt,a.campaign_id,a.country_code,coalesce(b.app_language, 'null_marker') as app_language,
        (a.spend / coalesce(b.unt, 1)) as spend,
        (a.impressions / coalesce(b.unt, 1)) as impressions,
        (a.gross_impressions / coalesce(b.unt, 1)) as gross_impressions,
        (a.clicks / coalesce(b.unt, 1)) as clicks,
        a.update_time,
        case when b.app_language is null then 1 else 0 end as needs_distribution
    from (
        select dt, campaign_id, country_code,
          sum(spend) spend,
          sum(impressions) impressions,
          sum(gross_impressions) gross_impressions,
          sum(clicks) clicks,
          max(update_time) update_time
        from dwd.dwd_ad_mg_ad_daily_report_view
        where dt = '${date_var}'
      --   and spend > 0
          and campaign_id is not null
          and campaign_id != ''
        group by 1, 2, 3
    ) a
    left join ad_match_user b on a.campaign_id = b.campaign_id
),dis_spend as (
    select
        r.dt,
        r.campaign_id,
        r.country_code,
        l.app_language,
        -- 直接使用原始花费乘以语言比例
        r.spend * (l.language_count / l.total_count) as spend,
        r.impressions * (l.language_count / l.total_count) as impressions,
        r.gross_impressions * (l.language_count / l.total_count) as gross_impressions,
        r.clicks * (l.language_count / l.total_count) as clicks,
        r.update_time
    from base_data r
    cross join lang_dis l
    where r.needs_distribution = 1
),
--   匹配到的数据与按权重比例分配的数据汇总
app_language_fix as (
    select
    dt, campaign_id, country_code, app_language,
    spend,
    impressions,
    gross_impressions,
    clicks,
    update_time
    from base_data a
    where needs_distribution = 0

    union all

    select
    dt, campaign_id, country_code, app_language,
    spend,
    impressions,
    gross_impressions,
    clicks,
    update_time
    from dis_spend b
),
-- platform 1:android  2：ios
-- 通过ad_match 归因表计算 各终端人数的比例系数---
platform_rate as  (
    select  dt ,
    campaign_id ,
    -- utm_source,
    count(distinct if(platform=2,user_id,null))/count(distinct if(platform in(1,2) ,user_id,null)) ios_rate,
    count(distinct if(platform=1,user_id,null))/count(distinct if(platform in(1,2) ,user_id,null)) Android_rate
    from
    dwd.dwd_ad_bs_ad_match_view
    where create_time>='${date_var}' and create_time<date_add('${date_var}',1 )
     --   and campaign_id =120214391389520618
      and is_valid_report_v3 = 1
      and campaign_id is not null  and campaign_id !=''
    group by  1,2
),
--  渠道投放返点比例表 -------------------
 channel_rate as (
    select  case when channel=1 then 'tt' when channel=2 then 'fb' end as channel,
        rate,
	    start_time,
	    end_time
    from  dim.dim_channel_fee_config_view
    where '${date_var}' >=to_date(start_time) and  '${date_var}'<to_date(end_time)  --  当前跑数时间(即投放时间）在生效时间与结束时间之间
    and channel_type =1
    group by  1,2,3,4
)
insert overwrite table  dwm.dwm_ad_advert_place_cost_1d partition(dt='${date_var}')
select bs.campaign_id, bs.country_code, cast(bs.platform as int ),bs.app_language, bs.campaign_name, bs.channel, bs.invest,
    bs.optimizer,op.optimizer_group_id,cast( bs.short_play_id as int),
 cast(bs.short_play_code as int), bs.account_id, bs.cost_amt, 
 if( fix.channel is not null,bs.cost_net_amt*fix.rate,bs.cost_net_amt) as cost_net_amt,
 bs.impress_cnt, bs.gross_impress_cnt, bs.click_cnt, bs.lst_update_time,bs.etl_tm

from (
-- --------android 的部分数据 --------- 
select 

a.campaign_id ,
nvl(a.country_code ,'') as country_code,
if(c.android_rate is not  null,1,-1) as platform , -- 1：匹配到的android   -1:位匹配到的android
a.app_language, -- 界面语言
b.campaign_name,b.channel,b.invest,b.optimizer,b.short_play_id,b.short_play_code,b.account_id,
cast(sum(a.spend*nvl(c.android_rate,0.5)) as decimal(20, 6))  as cost_amt , -- 投放费用
cast(sum(a.spend*nvl(c.android_rate,0.5)) as decimal(20, 6)) as cost_net_amt , -- 净投放费用（净消耗）
cast(sum(a.impressions*nvl(c.android_rate,0.5)) as decimal(20, 6)) as impress_cnt, -- 展示数
cast(sum(a.gross_impressions*nvl(c.android_rate,0.5)) as decimal(20, 6)) as gross_impress_cnt ,-- 总展示数
cast(sum(a.clicks*nvl(c.android_rate,0.5)) as decimal(20, 6)) as click_cnt , -- 点击数
max(a.update_time) lst_update_time ,
now() as etl_tm
from app_language_fix  a -- 投放费用表
 left join
     --  与投放维表的关系
 dim.dim_mg_campaign_info_view b
 on a.campaign_id =b.campaign_id
left join
platform_rate c  --  区分终端的投放费用
on   a.campaign_id =c.campaign_id  and  a.dt=c.dt
where
a.dt='${date_var}'
and a.campaign_id is not null and a.campaign_id!=''
group by 1,2,3,4 ,5,6,7,8,9,10,11
union  all
-- --------ios 的部分数据 ---------
select

a.campaign_id ,
nvl(a.country_code ,'') as country_code,
if(c.ios_rate  is not null ,2,-2) as platform , -- 2：匹配到的 ios   -12:位匹配到的 ios
a.app_language, -- 界面语言
b.campaign_name,b.channel,b.invest,b.optimizer,b.short_play_id,b.short_play_code,b.account_id,
cast(sum(a.spend*nvl(c.ios_rate,0.5)) as decimal(20, 6))  as cost_amt , -- 投放费用
cast(sum(a.spend*nvl(c.ios_rate,0.5)) as decimal(20, 6))  as cost_net_amt , -- 净投放费用（净消耗）
cast(sum(a.impressions*nvl(c.ios_rate,0.5)) as decimal(20, 6)) as impress_cnt, -- 展示数
cast(sum(a.gross_impressions*nvl(c.ios_rate,0.5)) as decimal(20, 6)) as gross_impress_cnt ,-- 总展示数
cast(sum(a.clicks*nvl(c.ios_rate,0.5)) as decimal(20, 6)) as click_cnt , -- 点击数
max(a.update_time) lst_update_time,
now() as etl_tm
from app_language_fix  a -- 投放费用表
 left join
     --  与投放维表的关系
 dim.dim_mg_campaign_info_view b
 on a.campaign_id =b.campaign_id
left join
platform_rate c  --  区分终端的投放费用
on   a.campaign_id =c.campaign_id  and  a.dt=c.dt
where
a.dt='${date_var}'
and a.campaign_id is not null and a.campaign_id!=''
group by 1,2,3,4 ,5,6,7,8,9,10,11
) bs
left join  --  获取优化师分组ID------
   (select optimizer_short_name,optimizer_group_id
    from dim.dim_mg_optimizer_view where  del_flag=0 and optimizer_short_name is not null and optimizer_short_name !=''
   ) op on bs.optimizer = op.optimizer_short_name
left join channel_rate fix on bs.channel=fix.channel  -- and  bs.dt>=(fix.start_time) and bs.dt<date(fix.end_time)  --   投放时间大于等于生效时间，小于结束时间
;




/* 建表语句
CREATE TABLE  dwm.`dwm_ad_advert_place_cost_1d` (
   `campaign_id` varchar(65533)   COMMENT "推广系列Id",
  `country_code` varchar(65533)  COMMENT "投放国家",
  `platform` int  COMMENT "1：匹配到的android   -1:未匹配到的android，2：匹配到的ios  -2:未匹配到的ios ",
  `app_language` varchar(65533) COMMENT "app界面语言",
  `campaign_name` varchar(65533)   COMMENT "推广系列名称",
  `channel` varchar(65533)   COMMENT "推广渠道",
  `invest` varchar(65533)   COMMENT "推广方式",
  `optimizer` varchar(65533)   COMMENT "优化师",
  `optimizer_group_id` varchar(65533) COMMENT "优化师分组ID",
  `short_play_id` int  COMMENT "推广剧id",
  `short_play_code` int  COMMENT "推广剧code",
  `account_id` varchar(65533)   COMMENT "广告账号ID",
  `cost_amt` decimal(20, 6)  COMMENT "投放费用",
  `cost_net_amt` decimal(20, 6)  COMMENT "净投放费用（扣除返点的钱）",
  `impress_cnt` decimal(20, 6)  COMMENT "展示次数",
  `gross_impress_cnt` decimal(20, 6)  COMMENT "总展示次数",
  `click_cnt` decimal(20, 6)  COMMENT "点击数",
  `lst_update_time` string  COMMENT "更新时间",
  `etl_tm` string  COMMENT "清洗时间"
) 
comment ' 广告推广费用轻度汇总表'
PARTITIONED BY (
  `dt` string COMMENT '投放时间' )
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet

*/