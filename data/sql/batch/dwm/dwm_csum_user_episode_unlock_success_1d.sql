/**
create table dwm.dwm_csum_user_episode_unlock_success_1d(
    user_id bigint comment "用户id",
    platform varchar(65533) comment "手机系统（1：android 2：ios)",
    os_version varchar(65533) comment "手机具体的系统版本例如 ios17,ios18等",
    sys_language varchar(65533) comment "系统语言",
    app_language varchar(65533) comment "界面语言",
    country_code varchar(65533) comment "国家代码",
    app_version varchar(65533) comment "app版本号",
    short_play_code bigint comment "剧code",
    episode         bigint comment "剧集",
    price           decimal(20,6) comment "当前剧集价格",
    is_auto         int comment "是否自动解锁",
    is_ep_end       int comment "是否是该部剧最后一集",
    account_coins    int comment "当前账户剩余金币",
    account_tickets   int comment "当前账户剩余bonus",
    lock_begin        int comment "解锁卡点",
    reg_tm string comment "注册日期（年月日-时分秒)",
    reg_days bigint comment "(事件时间-注册的日期）可以用来判断是否是新老用户",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "注册国家",
    reg_platform int comment "注册平台 1：android  2：iOS",
    fst_unlock_sp_id int comment "首次解锁剧id",
    unlock_cnt bigint comment "曝光次数",
    coins     bigint comment "金币数",
    boins     bigint comment "奖励币",
    fst_tm string comment "当天首次曝光时间",
    lst_tm string comment "当天末次曝光时间",
    etl_tm string comment "清洗时间"
) comment 'episode_unlock_success剧曝光轻度汇总表,(t-1)的数据'
partitioned by (dt string comment '日期')
stored as orcfile;

 */


insert overwrite table dwm.dwm_csum_user_episode_unlock_success_1d partition(dt='${date_var}')
with episode_unlock_success as (-- 要先去重
    select dt,user_id,event_id,server_time,platform,os_version,sys_language,app_language,country_code,app_version,
    u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id
    ,coins
    ,bonus
    ,short_play_code
    ,episode
    ,price
    ,is_auto
    ,is_ep_end
    ,account_coins
    ,account_tickets
    ,lock_begin

    from(
        select a.dt,
               a.user_id,
               a.event_id,
               a.server_time,
               a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
               u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id
               ,get_json_object(event_extra,'$.coins')             as      coins
               ,get_json_object(event_extra,'$.bonus')             as      bonus
               ,get_json_object(event_extra,'$.reel_id')           as      short_play_code
               ,get_json_object(event_extra,'$.episode')           as      episode
               ,get_json_object(event_extra,'$.price')             as      price
               ,get_json_object(event_extra,'$.is_auto')           as      is_auto
               ,get_json_object(event_extra,'$.is_ep_end')         as      is_ep_end
               ,get_json_object(event_extra,'$.account_coins')     as      account_coins
               ,get_json_object(event_extra,'$.account_tickets')   as      account_tickets
               ,get_json_object(event_extra,'$.lock_begin')        as      lock_begin
               ,row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,a.sort_field ) rn
        from dwd.dwd_flow_app_event_all_user a
        where a.dt='${date_var}' and a.event_name in ('episode_unlock_success') and a.u_device_id is not null
    )t1
    where rn=1
)
select a.user_id,
       a.platform,
       a.os_version,
       a.sys_language,
       a.app_language,
       a.country_code,
       a.app_version,

       cast(a.short_play_code as bigint) as short_play_code,
       cast(a.episode as bigint)         as episode,
       cast(a.price as decimal(20,6))    as price,
       cast(a.is_auto as int)            as is_auto,
       cast(a.is_ep_end as int)          as is_ep_end,
       cast(a.account_coins as int)      as account_coins,
       cast(a.account_tickets as int)    as account_tickets,
       cast(a.lock_begin      as int)    as lock_begin,

       a.u_create_time as reg_tm,
       datediff(a.dt,date(a.u_create_time)) as reg_days,
       a.u_device_id as reg_device_id,
       a.u_country_code as reg_country_code,
       a.u_platform as reg_platform,
       a.u_short_play_id as fst_unlock_sp_id,
       count(1) as  unlock_cnt,-- 解锁次数
       sum(a.coins)   coins,
       sum(a.bonus)   bonus,

       min(server_time) as fst_tm , --  当天首次曝光时间
       max(server_time) as lst_tm,   -- 当天末次曝光时间
       current_timestamp() as etl_tm
from episode_unlock_success a
group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21;