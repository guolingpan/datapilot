/*CREATE TABLE ads.ads_core_metrics (
  `dt` date NOT NULL COMMENT '每天,如2015-07-02',
  `hours` int NOT NULL COMMENT '小时,如1就是0-1区间',
  `channel` string DEFAULT '' COMMENT '渠道',
  `platform` int COMMENT '平台 1-安卓 2-ios',
  `natural_users` int COMMENT '新增用户数中的自然用户数',
  `new_users` int COMMENT '新增用户数',
  `dau` int COMMENT 'dau,支持天就好,不用小时',
  `login_users` int COMMENT '登录人数(交互日活人数，为interactive,app_start,app_launch去重人数),支持天就好,不用小时',
  `app_start_users` int COMMENT 'app_start人数',
  `match_users_pull_drama_success` int COMMENT '归因用户中拉剧成功的用户数',
  `match_users` int COMMENT '归因新增',
  `pay_fail_users` int COMMENT '支付失败人数',
  `start_pay_users` int COMMENT '开始支付人数',
  `unsubscribe_count` int COMMENT '退订次数',
  `order_total` int COMMENT '订单总数',
  `total_income` decimal(16,4) COMMENT '总收入',
  `daily_active_users` int COMMENT '交互日活',
  `new_internal_purchase_users` int COMMENT '新增内购人数',
  `new_subscription_users` int COMMENT '新增订阅人数',
  `ads_scene_show_count` int COMMENT '展示数(广告场景)',
  `ads_scene_count` int COMMENT '场景数(广告场景)',
  `incentive_ads_show_count` int COMMENT '展示数(激励广告)',
  `incentive_ads_scene_count` int COMMENT '场景数(激励广告)',
  `etl_tm` datetime COMMENT '清洗时间',
  `app_start_devices` int COMMENT '启动deviceid数',
  `new_install_users` int COMMENT '新增安装数'
) ENGINE=OLAP
duplicate KEY(`dt`, `hours`)
COMMENT "核心指标数据表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `hours`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);*/

insert overwrite ads.ads_core_metrics partition(dt='${date_var}')
with user as (
select user_id,reg_tm,ifnull(platform,0) platform,if(channel is null or trim(channel) = '', '', channel) as channel,device_id
from(
    select coalesce(user_id,match_id) as user_id,platform,channel,reg_tm,device_id,
           row_number() over(partition by coalesce(user_id,match_id) order by dt) rn
    from ads.ads_wide_user_create_v3_1d
where dt<='${date_var}'
)a
where rn =1
),
active as (
select count(distinct a.user_id) as dau,count(distinct if(a.event_name = 'interactive' or a.event_name = 'app_start' or a.event_name = 'app_launch',a.user_id,null)) as login_users
from (select distinct user_id,event_name from dwm.dwm_user_wide_active_1d where dt = '${date_var}') a left join user b on a.user_id = b.user_id where a.user_id is not null
),
usercnt as (
select dt,hour(reg_tm) as hours,if(channel is null or trim(channel) = '', '', channel) as channel,ifnull(platform,0) platform,count(if(user_id is not null and match_id is null,user_id,null)) as natural_users,
count(coalesce(user_id,match_id)) as new_users,count(if(user_id is not null and match_id is null,null,user_id)) as match_users,bitmap_agg(coalesce(user_id,match_id)) as new_users_bit
from ads.ads_wide_user_create_v3_1d where dt = '${date_var}' and reg_tm is not null group by 1,2,3,4
),
appevent as (
select a.hours,b.platform,b.channel,count(distinct if(a.event_name='app_start',a.user_id,null)) as app_start_users,bitmap_agg(if(a.event_name='app_start',a.user_id,null)) as app_start_users_bit,
count(distinct if(event_name = 'parse_to_jump' and get_json_object(event_extra,'$.reel_id') != '',a.user_id,null)) as match_users_pull_drama_success,
count(distinct if(a.event_name='order_create_fail',a.user_id,null)) as pay_fail_users,
count(distinct
       if(
       (b.platform=1 and a.event_name='order_show') or
       (b.platform=2 and version_compare(a.app_version,'1.6.5') < 0 and a.event_name='order_create')
       or
       (b.platform=2 and version_compare(a.app_version,'1.6.5') >= 0 and a.event_name='order_show')
       ,a.user_id,null
       )
     ) as start_pay_users,
count(distinct if(a.event_name = 'interactive' or a.event_name = 'app_start' or a.event_name = 'app_launch',a.user_id,null)) as daily_active_users
,count(if(a.event_name='ad_real_impressions',a.user_id,null)) as ads_scene_show_count,
count(case when version_compare(a.app_version,'1.2.3')=-1 then if((a.event_name = 'ad_placement_show' and get_json_object(a.event_extra,'$.type') != 'reward') or a.event_name = 'watch_ad_click',a.user_id,null)
else if(a.event_name='ad_placement_show',a.user_id,null) end) as ads_scene_count,
count(if (a.event_name = 'ad_real_impressions' and get_json_object(a.event_extra,'$.type') = 'reward',a.user_id,null)) as incentive_ads_show_count,
count(case when version_compare(a.app_version,'1.2.3')=-1 then if(a.event_name='watch_ad_click',a.user_id,null)
else if(a.event_name = 'ad_placement_show' and get_json_object(a.event_extra,'$.type') = 'reward',a.user_id,null) end) as incentive_ads_scene_count
from (
select hour(server_time) as hours,user_id,event_name,event_extra,app_version from dwd.dwd_flow_app_event_all_view where dt = '${date_var}'
  and event_name in ('app_start','parse_to_jump','order_create_fail','order_show','order_create','interactive','app_launch','ad_real_impressions','ad_placement_show','watch_ad_click')
) a left join user b on a.user_id = b.user_id where a.user_id is not null group by 1,2,3
),
newuserstart as (
select channel,platform,hours,bitmap_union_count(app_start_users) app_start_users from (
select a.channel,a.platform,a.hours,bitmap_and(a.new_users_bit,b.app_start_users_bit) as app_start_users from usercnt a left join appevent b on a.channel = b.channel and a.platform = b.platform and a.hours = b.hours
) a group by 1,2,3
),
sub as (
select a.hours,b.platform,b.channel,count(*) as unsubscribe_count from (
select hour(create_time) as hours,user_id from dwd.dwd_trade_subscription_user_view where dt = '${date_var}' and status in (5)
union all
select hour(pay_time) as hours,user_id from dwd.dwd_trade_bs_order_view where dt= '${date_var}' and order_status in (5)
) a left join user b on a.user_id = b.user_id where a.user_id is not null group by 1,2,3
),
ord as (
select a.hours,b.platform,b.channel,count(if (a.otype<>'imp',a.user_id,null)) as order_total,sum(a.pay_amt) as total_income from (
 select hour(pay_time) as hours,user_id,'order' as otype, dollar as pay_amt  from  dwd.dwd_trade_bs_order_view where dt= '${date_var}' and order_status in (2,5)
union all 
 select hour(create_time) as hours,user_id,'sub' as otype, real_dollar as pay_amt from  dwd.dwd_trade_subscription_user_view where dt= '${date_var}' and status in (1,5)
 union all
 select hour(server_time) as hours,user_id,'imp' as otype,get_json_object(event_extra,'$.ecpm') as pay_amt from  dwd.dwd_flow_app_event_all_view where dt='${date_var}' and event_name='ad_impressions'
and user_id is not null
 ) a left join user b on a.user_id = b.user_id where a.user_id is not null group by 1,2,3
),
newuser as (
select dt,hour(reg_tm) as hours,if(channel is null or trim(channel) = '', '', channel) as channel,ifnull(platform,0) platform,coalesce(user_id,match_id) as user_id
from ads.ads_wide_user_create_v3_1d where dt = '${date_var}' and reg_tm is not null
),
neword as (
select a.hours,b.platform,b.channel,count(distinct if (a.otype='order',a.user_id,null)) as new_internal_purchase_users,count(distinct if (a.otype='sub',a.user_id,null)) as new_subscription_users from (
 select hour(pay_time) as hours,user_id,'order' as otype  from  dwd.dwd_trade_bs_order_view where dt= '${date_var}' and order_status in (2,5)
union all 
 select hour(create_time) as hours,user_id,'sub' as otype from  dwd.dwd_trade_subscription_user_view where dt= '${date_var}' and status in (1,5)
 ) a inner join newuser b on a.user_id = b.user_id where a.user_id is not null and b.user_id is not null group by 1,2,3
),
installstart as (
select a.hours,a.platform,a.channel,count(distinct a.device_id) new_install_users,count(distinct b.device_id) app_start_devices from (
select hour(reg_tm) as hours,if(channel is null or trim(channel) = '', '', channel) as channel,ifnull(platform,0) platform,device_id
from ads.ads_wide_user_create_v3_1d where dt = '${date_var}' and reg_tm is not null and user_id is not null
) a left join (
select a.hours,b.platform,b.channel,a.device_id
from (
select hour(server_time) as hours,user_id,device_id from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name='app_start'
) a left join user b on a.user_id = b.user_id where a.user_id is not null
) b on a.hours=b.hours and a.platform=b.platform and a.channel=b.channel and a.device_id=b.device_id
group by 1,2,3
)
select a.dt,a.hours,a.channel,a.platform,a.natural_users,a.new_users,b.dau,b.login_users,g.app_start_users,c.match_users_pull_drama_success,a.match_users,c.pay_fail_users,c.start_pay_users
,ifnull(d.unsubscribe_count,0) unsubscribe_count,e.order_total,e.total_income,c.daily_active_users,ifnull(f.new_internal_purchase_users,0) new_internal_purchase_users,ifnull(f.new_subscription_users,0) new_subscription_users,c.ads_scene_show_count,c.ads_scene_count,c.incentive_ads_show_count
,c.incentive_ads_scene_count,now() as etl_tm,h.app_start_devices,h.new_install_users
from usercnt a 
left join active b on 1 = 1
left join appevent c on a.channel = c.channel and a.platform = c.platform and a.hours = c.hours
left join sub d on a.channel = d.channel and a.platform = d.platform and a.hours = d.hours
left join ord e on a.channel = e.channel and a.platform = e.platform and a.hours = e.hours
left join neword f on a.channel = f.channel and a.platform = f.platform and a.hours = f.hours
left join newuserstart g on a.channel = g.channel and a.platform = g.platform and a.hours = g.hours
left join installstart h on a.channel = h.channel and a.platform = h.platform and a.hours = h.hours
order by a.hours,a.channel,a.platform
