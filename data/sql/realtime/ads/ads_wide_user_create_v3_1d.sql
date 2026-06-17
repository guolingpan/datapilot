/**
create table ads.ads_wide_user_create_v3_1d(
    dt               date comment '统计日期,用户新增日期',
    md5_key          string comment 'md5_key',
    user_id          bigint comment '注册用户id',
    match_id         bigint comment '归因用户id',
    country_code     string comment '国家code',
    platform         string comment '设备类型',
    os_version       string comment '系统版本',
    app_language     string comment '语言',
    app_version      string comment '应用版本',
    campaign_id      string comment 'Campaign ID',
    campaign_name    string comment 'Campaign Name',
    short_play_code  string comment '短剧',
    short_play_name  string comment '短剧名',
    channel          string comment '渠道',
    invest           string comment '投放方式',
    optimizer        string comment '优化师',
    optimizer_group_id bigint comment '优化师组id',
    is_app_report      smallint comment '是否安装',
    is_subscription    smallint comment '是否订阅用户(1是0否)',
    is_order           smallint comment '是否内购用户(1是0否)',
    etl_tm             datetime comment '清洗时间'
) ENGINE = OLAP
primary KEY(dt,md5_key) comment '用户信息表_多维度'
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(dt) BUCKETS 1
PROPERTIES (
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false"
);

 */

insert overwrite ads.ads_wide_user_create_v3_1d partition (dt='${date_var}')
with ad as (
    select t2.dt,t2.user_id, t2.campaign_id, t2.campaign_name, t2.short_play_code, t2.channel, t2.invest, t2.optimizer,b.country_code,t2.account_id,
           b.platform,b.create_time,b.device_id
    from(
        select dt,user_id,campaign_id,cp_campaign_name as campaign_name,cp_short_play_code as short_play_code,cp_channel as channel,
               cp_invest as invest,cp_optimizer as optimizer,cp_account_id as account_id
        from(
            select dt,user_id, campaign_id, cp_campaign_name, cp_short_play_code, cp_channel, cp_invest, cp_optimizer,cp_account_id,
                   row_number() over (partition by dt,user_id order by create_time,campaign_id, cp_campaign_name, cp_short_play_code, cp_channel, cp_invest, cp_optimizer,cp_account_id) rn
            from dwd.dwd_ad_bs_ad_match_view ad
            where dt='${date_var}' and is_valid_report_v3 = 1
        )t1
        where rn=1
    )t2 left join dim.dim_user_account_view b on t2.user_id=b.user_id
),order_info as (
    select dt,user_id,max(order_user_id) as order_user_id,max(subscribe_user_id) as subscribe_user_id
    from(
        select dt,user_id,user_id as order_user_id,null as subscribe_user_id
        from dwm.dwm_trade_user_order_1d
        where dt='${date_var}' and order_status=2
        union all
        select dt,user_id,null as order_user_id,user_id as subscribe_user_id
        from dwm.dwm_trade_user_subscribe_1d
        where dt='${date_var}' and status=1
    ) order_t1
    group by 1,2
),register as (
    select dt,user_id,os_version,app_language,app_version
    from(-- 首次
        select dt,user_id,server_time,os_version,app_language,app_version,
               row_number() over(partition by dt,user_id order by server_time,os_version,app_language,app_version) rn2
        from(-- 事件去重
            select dt,event_id,event_name,user_id,server_time,os_version,app_language,app_version,
                   row_number() over(partition by dt,event_id,event_name order by server_time desc) rn
            from dwd.dwd_flow_app_event_all_view
            where dt='${date_var}'and event_name='register' and user_id is not null
        ) a1
        where rn=1
    ) a2
    where rn2=1
),active as (
    select dt,user_id, os_version, app_version, app_language
    from (
        select dt,user_id,os_version,app_version,app_language,
               row_number() over (partition by dt,user_id order by fst_tm,os_version,app_version,app_language) rn
        from dwm.dwm_user_wide_active_1d
        where dt='${date_var}'
    )active_t1
    where rn=1
)
select '${date_var}' as dt,
    md5(concat_ws('_',acc.user_id,ad.user_id)) as md5_key,
    acc.user_id, -- 全新新增
    ad.user_id as match_uid, -- 归因新增
    coalesce(acc.create_time,ad.create_time) as reg_tm,
    datediff('${date_var}',coalesce(acc.create_time,ad.create_time)) as reg_days,
    lower(coalesce(acc.country_code,ad.country_code)) as country_code,
    lower(coalesce(acc.platform,ad.platform)) as platform,
    coalesce(acc.device_id,ad.device_id) as device_id,
    coalesce(active.os_version,register.os_version) as os_version,
    coalesce(active.app_language,register.app_language) as app_language,-- 可能需要个映射表,
    coalesce(active.app_version,register.app_version) as app_version,
    ad.campaign_id, -- campaign_id
    ad.campaign_name, -- campaign_name
    ad.short_play_code, -- 短剧code
    sp.short_play_name, -- 短剧名
    ad.channel, -- 渠道
    ad.invest, -- 投放方式
    ad.optimizer, -- 优化师
	ad.account_id, -- 账号Id
    op.optimizer_group_id, -- 优化师组id
    op.optimizer_group_name, -- 优化师组名
    if(report.user_id is not null,1,0) as is_app_report,
    if(order_info.subscribe_user_id is not null,1,0) as is_subscribe, -- 订阅用户
    if(order_info.order_user_id is not null,1,0) as is_order, -- 内购用户
    now() as etl_tm
from (
    select user_id,country_code,platform,create_time,device_id
    from dim.dim_user_account_view
    where create_time >= '${date_var}' and create_time < date_add('${date_var}', interval 1 day)
)acc
full join ad on acc.user_id=ad.user_id
left join dim.dim_short_play_id_info sp on ad.short_play_code=sp.short_play_code
left join dim.dim_mg_optimizer_view op on ad.optimizer=op.optimizer_short_name and optimizer_short_name!=''
     and optimizer_short_name is not null and op.del_flag=0
left join order_info on coalesce(acc.user_id,ad.user_id)=coalesce(order_info.order_user_id,order_info.subscribe_user_id)
left join active on coalesce(acc.user_id,ad.user_id)=active.user_id
left join (select user_id from dim.dim_bs_app_report_view where date(create_time)='${date_var}' group by 1) report
     on coalesce(acc.user_id,ad.user_id)=report.user_id
left join register on coalesce(acc.user_id,ad.user_id)=register.user_id;