-- ps ：此表只能在ds按升序日期进行补数重跑数据

--  platform （1，-1:android ） （2，-2：ios）
insert overwrite  dwm.dwm_ad_material_cost_1d partition(dt='2025-07-30')


with fst_app_language as (
  select dt, user_id, app_language
  from (
    select dt, user_id, app_language, server_time
    from dwd.dwd_flow_app_event_all_view
    where dt = '2025-07-30'
      and event_name in ('app_start','app_launch','interactive','active','active_user')
    qualify row_number() over (partition by dt, event_id, event_name order by server_time desc) = 1
  ) a
  qualify row_number() over (partition by user_id order by server_time, app_language) = 1
),
ad_match_user as (
  select
    a.dt,
    a.campaign_id,
    b.app_language,
    a.user_id,
    count(1) over (partition by campaign_id) as unt
  from dwd.dwd_ad_bs_ad_match_view a
  left join fst_app_language b
    on a.dt = b.dt
    and a.user_id = b.user_id
  where a.dt = '2025-07-30'
    and a.is_valid_report_v3 = 1
),


lang_dis as ( -- 计算各语言的比例--------------
  select
    app_language,
    count(1) as language_count,
    sum(count(1)) over () as total_count
  from ad_match_user
  where app_language is not null
  group by 1
),
base_data as (
  select
    a.dt,
    a.campaign_id,
    a.ad_id,
    coalesce(b.app_language, 'null_marker') as app_language,
    (a.spend / ifnull(b.unt, 1)) as spend,
    (a.impressions / ifnull(b.unt, 1)) as impressions,
    (a.clicks / ifnull(b.unt, 1)) as clicks,
    a.update_time,
    case when b.app_language is null then 1 else 0 end as needs_distribution
  from (
    select
      start_time_day dt, campaign_id,ad_id,
      sum(spend) spend,
      sum(impressions) impressions,
      sum(clicks) clicks,
      max(update_time) update_time
    from dwd.dwd_ad_mg_material_daily_report_view
    where start_time_day = '2025-07-30'
  --   and spend > 0
      and campaign_id is not null
      and campaign_id != ''
    group by 1,2,3
  ) a
  left join ad_match_user b
    on a.campaign_id = b.campaign_id
),



 --  select app_language ,language_count,total_count,language_count/total_count from lang_dis order by 1


dis_spend as (
  select
    r.dt,
    r.campaign_id,
    r.ad_id,
    l.app_language,
    -- 直接使用原始花费乘以语言比例
    r.spend * (l.language_count / l.total_count) as spend,
    r.impressions * (l.language_count / l.total_count) as impressions,
    r.clicks * (l.language_count / l.total_count) as clicks,
    r.update_time
  from base_data r
  cross join lang_dis l
  where r.needs_distribution = 1
),

--   匹配到的数据与按权重比例分配的数据汇总
app_language_fix as (
  select
    dt, campaign_id,ad_id, app_language,
    spend,
    impressions,
    clicks,
    update_time
  from base_data
  where needs_distribution = 0

  union all

  select
    dt, campaign_id,ad_id, app_language,
    spend,
    impressions,
    clicks,
    update_time
  from dis_spend
),


-- -------------------- 第二部分 通过ad_match 归因表计算 各终端人数的比例系数---
  platform_rate as  (
 select  dt ,
campaign_id ,
-- utm_source,
count(distinct if(platform=2,user_id,null))/count(distinct if(platform in(1,2) ,user_id,null)) ios_rate,
count(distinct if(platform=1,user_id,null))/count(distinct if(platform in(1,2) ,user_id,null)) Android_rate
from
dwd.dwd_ad_bs_ad_match_view
where dt='2025-07-30'
 --   and campaign_id =120214391389520618
  and is_valid_report_v3 = 1
  and campaign_id is not null  and campaign_id !=''
group by  1,2
order by 1
)

,
--  -----------------    第三部分 渠道投放返点比例表 -------------------
 channel_rate as
(select  case when channel=1 then 'tt' when channel=2 then 'fb' end as channel,
        rate,
	    start_time,
	    end_time
	  from  dim.dim_channel_fee_config_view
where
'2025-07-30' >=date(start_time) and  '2025-07-30'<date(end_time)  --  当前跑数时间(即投放时间）在生效时间与结束时间之间
 and channel_type =1
 group by  1,2,3,4 )


-- -------------------------第四部分 数据汇总 --------------------------------


select bs.dt, bs.campaign_id,bs.ad_id,bs.platform,
bs.app_language,
bs.campaign_name, bs.channel, bs.invest, bs.optimizer,op.optimizer_group_id, bs.short_play_id,
 bs.short_play_code, bs.account_id, bs.cost_amt,
 if( fix.channel is not null,bs.cost_net_amt*fix.rate,bs.cost_net_amt) as cost_net_amt,
 bs.impress_cnt, bs.click_cnt, bs.lst_update_time,bs.etl_tm

from (
-- --------android 的部分数据 ---------
select
 a.dt ,
a.campaign_id ,
a.ad_id,
if(c.android_rate is not null ,1,-1) as platform , -- 1：匹配到的android   -1:位匹配到的android
a.app_language, -- 界面语言
b.campaign_name,b.channel,b.invest,b.optimizer,b.short_play_id,b.short_play_code,b.account_id,
sum(a.spend*ifnull(c.android_rate,0.5))  as cost_amt , -- 投放费用
sum(a.spend*ifnull(c.android_rate,0.5))  as cost_net_amt , -- 净投放费用（净消耗）
sum(a.impressions*ifnull(c.android_rate,0.5)) as impress_cnt, -- 展示数
sum(a.clicks*ifnull(c.android_rate,0.5)) as click_cnt , -- 点击数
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
a.dt='2025-07-30'
and a.campaign_id is not null and a.campaign_id!=''
group by 1,2,3,4 ,5,6,7,8,9,10,11,12
union  all
-- --------ios 的部分数据 ---------
select
 a.dt ,
a.campaign_id ,
a.ad_id,
if(c.ios_rate  is not null ,2,-2) as platform , -- 2：匹配到的 ios   -12:位匹配到的 ios
a.app_language, -- 界面语言
b.campaign_name,b.channel,b.invest,b.optimizer,b.short_play_id,b.short_play_code,b.account_id,
sum(a.spend*ifnull(c.ios_rate,0.5))  as cost_amt , -- 投放费用
sum(a.spend*ifnull(c.ios_rate,0.5))  as cost_net_amt , -- 净投放费用（净消耗）
sum(a.impressions*ifnull(c.ios_rate,0.5)) as impress_cnt, -- 展示数
sum(a.clicks*ifnull(c.ios_rate,0.5)) as click_cnt , -- 点击数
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
a.dt='2025-07-30'
and a.campaign_id is not null and a.campaign_id!=''
group by 1,2,3,4 ,5,6,7,8,9,10,11,12
) bs
left join  --  获取优化师分组ID------
   (select optimizer_short_name,optimizer_group_id  from dim.dim_mg_optimizer_view where  del_flag=0 and optimizer_short_name is not null and optimizer_short_name !=''  ) op
   on bs.optimizer = op.optimizer_short_name
left join
channel_rate fix
on bs.channel=fix.channel