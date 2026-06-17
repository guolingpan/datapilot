/**
create table dwm.dwm_ad_user_ad_impressions_1d(
    user_id bigint comment "用户id",
    platform varchar(65533) comment "手机系统（androidios)",
    os_version varchar(65533) comment "手机具体的系统版本例如 ios17,ios18等",
    sys_language varchar(65533) comment "系统语言",
    app_language varchar(65533) comment "界面语言",
    country_code varchar(65533) comment "国家代码",
    app_version varchar(65533) comment "app版本号",
    type varchar(65533) comment "reward:激励视频,native:原生,interstitial:插屏",
    ad_placement varchar(65533) comment "广告场景",
    ad_unit_id varchar(65533) comment "广告单元id",
    ad_unit_name varchar(65533) comment "广告单元名称",
    short_play_code bigint comment "剧code",
    episode bigint comment "剧集（表示第几集）",
    ad_platform varchar(65533) comment "广告聚合平台",
    ad_mediation_name varchar(65533) comment "广告平台",
    lock_begin varchar(65533) comment "解锁卡点",
    ab_test_id bigint comment "AB实验ID（cms）",
    level_type varchar(65533) comment "实验名",
    level_num varchar(65533) comment "实验分组",
    currencyCode varchar(65533) comment "单位",
    reg_tm string comment "注册日期（年月日-时分秒)",
    reg_days bigint comment "(事件时间-注册的日期）可以用来判断是否是新老用户",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "国家编码",
    reg_platform int comment "平台 1-安卓 2-ios",
    fst_unlock_sp_id bigint comment "首次解锁剧id",
    ad_match_id bigint comment "归因id",
    campaign_id varchar(65533) comment "广告系列id",
    show_cnt bigint comment "展示次数",
    ecpm decimal(32, 12) comment "广告收入",
    impressions_duration bigint comment "展示时长,单位s",
    fst_tm string comment "当天首次展示时间",
    lst_tm string comment "当天末次展示时间",
    etl_tm string comment "清洗时间"
) comment 'ad_impressions广告成功展示轻度汇总表'
partitioned by (dt string comment '日期')
row format delimited fields terminated by '\001' lines terminated by '\n'
stored as parquet;

 */

insert overwrite dwm.dwm_ad_user_ad_impressions_1d partition (dt='${date_var}')
with a as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version,
           u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,
               u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id,
               row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field) rn
        from dwd.dwd_flow_app_event_all_user
        where dt='${date_var}'and event_name='ad_impressions' and user_id is not null and u_device_id is not null
    ) a1
    where rn=1
)
select a.user_id,a.platform,a.os_version,a.sys_language,a.app_language,
       a.country_code,a.app_version,
       get_json_object(event_extra,'$.type') as type,
       get_json_object(event_extra,'$.ad_placement') as ad_placement,
       get_json_object(event_extra,'$.ad_unit_id') as ad_unit_id,
       get_json_object(event_extra,'$.ad_unit_name') as ad_unit_name,
       cast(get_json_object(event_extra,'$.reel_id') as bigint) as short_play_code,
       cast(get_json_object(event_extra,'$.episode') as bigint) as episode,
       get_json_object(event_extra,'$.ad_platform') as ad_platform,
       get_json_object(event_extra,'$.ad_mediation_name') as ad_mediation_name,
       get_json_object(event_extra,'$.lock_begin') as lock_begin,
       cast(get_json_object(event_extra,'$.ab_test_id') as bigint) as ab_test_id,
       get_json_object(event_extra,'$.level_type') as level_type,
       get_json_object(event_extra,'$.level') as level_num,
       get_json_object(event_extra,'$.currencyCode') as currencyCode,
       u_create_time as reg_tm,
       datediff(a.dt,u_create_time) as reg_days,
       u_device_id as reg_device_id,
       u_country_code as reg_country_code,
       u_platform as reg_platform,
       u_short_play_id as fst_unlock_sp_id,
       adm.id as ad_match_id,
       adm.campaign_id,
       count(1) as  impressions_cnt,-- 展示次数
       sum(cast(get_json_object(event_extra,'$.ecpm') as decimal(32,12))) as  ecpm,
       sum(get_json_object(event_extra,'$.impressions_duration')) as  impressions_duration,
       min(server_time) as fst_tm , --  当天首次展示时间
       max(server_time) as lst_tm ,  -- 当天末次展示时间
       current_timestamp() as etl_tm
from a
left join  (-- 具体匹配
    select id, user_id, campaign_id, create_time, create_time2
    from(
        select id, user_id, campaign_id, create_time,lead(create_time,1,'9999-12-31 23:59:59') over(partition by user_id order by create_time)  create_time2
        from dwd.dwd_ad_bs_ad_match_view
        where  is_valid_report_v3 = 1 and trim(campaign_id) <>  ''
    ) t
) adm  on a.user_id = adm.user_id and a.server_time >=adm.create_time and a.server_time <adm.create_time2
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28