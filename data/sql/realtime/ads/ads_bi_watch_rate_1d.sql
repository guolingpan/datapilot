/*
create table ads.ads_bi_watch_rate_1d(
     dt               date comment '统计日期',
     country_code     string comment '国家',
     platform         string comment '平台',
     os_version         string comment '系统版本',
     app_language     string comment '语言',
     app_version         string comment 'app版本',
     channel       string comment '渠道',
     user_type     string comment '用户类型',
     short_play_code      bigint comment '短剧长码',
     campaign_id      string comment 'Campaign ID',
     optimizer_group_name    string comment '优化师分组名称',
     optimizer  string comment '优化师',
     invest  string comment '推广方式',
     campaign_name          string comment 'Campaign Name',
     jump           int comment 'parse_to_jump人数',
     install        int comment 'start_to_parse人数',
     enter_cnt int comment '进入剧人数',
     reel_play_cnt      int comment '进入沉浸页并播放的人数',
     active_cnt    int comment '交活人数',
     enter_scene_cnt           int comment '进入沉浸页的人数',
     eff_watch_cnt        int comment '有效播放人数',
     show_cnt        int comment '人均剧曝光次数',
     play_cnt        int comment '人均进入剧集数',
     short_cnt        int comment '人均播放剧数',
     play_time_cnt        int comment '人均有效播放集数',
     play_real_seconds        int comment '人均播放时长',
     feed_user_cnt        int comment 'Feed流浏览人数',
     feed_from_user_cnt        int comment 'Feed流沉浸页进入人数',
     feed_real_cnt        int comment 'Feed流有效播放次数',
     feed_enter_cnt        int comment 'Feed流进入次数',
     etl_tm             datetime comment '清洗时间'
) ENGINE = OLAP
DUPLICATE KEY(dt) comment '播放报表'
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(dt) BUCKETS 1
PROPERTIES (
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false"
);
*/

insert overwrite ads.ads_bi_watch_rate_1d partition (dt='${date_var}')
with user as(
select '${date_var}' as dt,
    if(a.country_code is null or trim(a.country_code) = '', 'other', a.country_code) as country_code,
    ifnull(a.platform,0) as platform,
    case when a.platform=1 and split(a.os_version,'\.')[1] is not null then concat('Android',' ',split(a.os_version,'\.')[1])
         when a.platform=2 and split(a.os_version,'\.')[1] is not null then concat('iOS',' ',split(a.os_version,'\.')[1])
         else 'other' end as os_version,
    if(a.app_language is null or trim(a.app_language) = '', 'other', a.app_language) as app_language,
    if(a.app_version is null or trim(a.app_version) = '', 'other', a.app_version) as app_version,
    if(a.channel is null or trim(a.channel) = '', 'other', a.channel) as channel,
    case when (a.reg_days = 0) then 'D0' when (a.reg_days >= 1 and a.reg_days <= 7) then 'D1-D7' else 'D8+' end as user_type,
    if(a.short_play_code is null or trim(a.short_play_code) = '', 'other', a.short_play_code) as short_play_code,
    if(a.short_play_name is null or trim(a.short_play_name) = '', 'other', a.short_play_name) as short_play_name,
    if(a.campaign_id is null or trim(a.campaign_id) = '', 'other', a.campaign_id) as campaign_id,
    if(a.campaign_name is null or trim(a.campaign_name) = '', 'other', a.campaign_name) as campaign_name,
    if(a.optimizer_group_id is null or trim(a.optimizer_group_id) = '', -1, a.optimizer_group_id) as optimizer_set_id,
    if(a.optimizer_group_name is null or trim(a.optimizer_group_name) = '', 'other', a.optimizer_group_name) as optimizer_group_name,
    if(a.optimizer is null or trim(a.optimizer) = '', 'other', a.optimizer) as optimizer,
    if(a.invest is null or trim(a.invest) = '', 'other', a.invest) as invest,
    user_id
from(
    select dt,coalesce(user_id,match_id) as user_id,datediff('${date_var}',reg_tm) as reg_days,country_code,platform,os_version,app_language,app_version,campaign_id,
           campaign_name,short_play_code,short_play_name,channel,invest,optimizer,optimizer_group_id,optimizer_group_name,
           row_number() over(partition by coalesce(user_id,match_id) order by dt) rn
    from ads.ads_wide_user_create_v3_1d
    where dt<='${date_var}'
)a
where rn =1
),
request as (
select user_id,if(sum(jump)>0,1,0) jump,if(sum(install)>0,1,0) install from(
select user_id,if(event_name = 'parse_to_jump' and get_json_object(event_extra,'$.reel_id') != '',1,0) jump,
if(event_name = 'start_to_parse' and get_json_object(event_extra,'$.reel_id') != '',1,0) install from dwd.dwd_flow_app_event_all_view
where dt='${date_var}' and event_name in ('parse_to_jump','start_to_parse')) a group by user_id
),
enter_reel_play as (
select distinct user_id from dwm.dwm_watch_user_enter_reel_play_1d where dt = '${date_var}'
),
reel_play as (
select user_id,count(distinct if(scene='immersion',concat_ws('_', short_play_code, episode),null)) as play_cnt,count(distinct short_play_code) as short_cnt
,count(if(scene='shorts',user_id,null)) as feed_user_cnt,count(if(page_from='shorts' and scene='immersion',user_id,null)) as feed_from_user_cnt
,sum(if(page_from='shorts' and scene='shorts',watch_cnt,0)) as feed_enter_cnt
from dwm.dwm_watch_user_reel_play_1d where dt = '${date_var}' group by user_id
),
active as (
select distinct user_id from dwm.dwm_user_wide_active_1d where dt = '${date_var}' and event_name in ('interactive','app_start','app_launch')
),
playtime as (
select user_id,count(distinct concat_ws('_', short_play_code, episode)) as play_time_cnt,sum(if(scene='shorts',eff_watch_cnt,0)) as feed_real_cnt
from dwm.dwm_watch_user_play_time_real_1d where dt = '${date_var}' and eff_watch_cnt > 0 group by user_id
),
reelshow as (
-- select user_id,count(distinct short_play_code) show_cnt from dwm.dwm_flow_user_reel_show_1d where dt = '${date_var}' group by user_id
    select a.* from (select user_id,count(distinct get_json_object(event_extra, 'reel_id')) show_cnt from dwd.dwd_flow_app_event_all_view where dt = '${date_var}' and event_name = 'reel_show' group by user_id) a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
),
playtimereal as (
select user_id,sum(get_json_object(event_extra,'$.seconds')) play_real_seconds from dwd.dwd_flow_app_event_all_view
where dt='${date_var}' and event_name in ('play_time_real') and get_json_object(event_extra,'$.seconds') > 0 and get_json_object(event_extra,'$.seconds') < 300
group by user_id
)
select a.dt,a.country_code,a.platform,a.os_version,a.app_language,a.app_version,a.channel,a.user_type,a.short_play_code,a.campaign_id,a.optimizer_group_name,a.optimizer,a.invest,a.campaign_name,
       sum(b.jump) as jump,sum(b.install) as install, --拉剧率
       count(distinct c.user_id) as enter_cnt, --进入剧人数
       count(distinct d.user_id) as reel_play_cnt, count(distinct e.user_id) as active_cnt, --剧集播放率
       count(distinct c.user_id) as enter_scene_cnt, --剧集进入率
       count(distinct f.user_id) as eff_watch_cnt, --有效播放人数
       sum(g.show_cnt) as show_cnt, --人均剧曝光次数
       sum(d.play_cnt) as play_cnt, --人均进入剧集数
       sum(d.short_cnt) as short_cnt, --人均播放剧数
       sum(f.play_time_cnt) as play_time_cnt, --人均有效播放集数
       sum(h.play_real_seconds) as play_real_seconds, --人均播放时长
       sum(if(d.feed_user_cnt>0,1,0)) as feed_user_cnt, --Feed流浏览人数
       sum(if(d.feed_from_user_cnt>0,1,0)) as feed_from_user_cnt, --Feed流沉浸页进入人数
       sum(f.feed_real_cnt) as feed_real_cnt, --Feed流有效播放次数
       sum(d.feed_enter_cnt) as feed_enter_cnt, --Feed流进入次数
       now() as etl_tm --清洗时间
from user a
         left join request b on a.user_id = b.user_id
         left join enter_reel_play c on a.user_id = c.user_id
         left join reel_play d on a.user_id = d.user_id
         left join active e on a.user_id = e.user_id
         left join playtime f on a.user_id = f.user_id
         left join reelshow g on a.user_id = g.user_id
         left join playtimereal h on a.user_id = h.user_id
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14
;