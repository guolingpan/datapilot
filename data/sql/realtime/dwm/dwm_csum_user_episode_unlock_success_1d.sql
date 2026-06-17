insert overwrite  dwm.dwm_csum_user_episode_unlock_success_1d partition(dt='${date_var}')
with episode_unlock_success as (-- 要先去重
    select dt,user_id,event_id,server_time,platform,os_version,sys_language,app_language,country_code,app_version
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
               a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version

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
               ,row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) rn
        from dwd.dwd_flow_app_event_all_view  a
        where a.dt='${date_var}' and a.event_name in ('episode_unlock_success')
    )t1
    where rn=1
)
select  a.dt,
        a.user_id,
        md5(concat_ws('-',
        a.user_id,a.platform,a.os_version,a.sys_language,a.country_code,a.app_language,a.app_version,
        a.short_play_code,
        a.episode,
        a.price,
        a.is_auto,
        a.is_ep_end,
        a.account_coins,
        a.account_tickets,
        a.lock_begin
        )) as md5_key,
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

       b.create_time as reg_tm,
       datediff(a.dt,date(b.create_time)) as reg_days,
       b.device_id as reg_device_id,
       b.country_code as reg_country_code,
       b.platform as reg_platform,
       b.short_play_id as fst_unlock_sp_id,
       count(1) as  unlock_cnt,-- 解锁次数
       sum(a.coins)   coins,
       sum(a.bonus)   bonus,

       min(server_time) as fst_tm , --  当天首次曝光时间
       max(server_time) as lst_tm,   -- 当天末次曝光时间
       current_timestamp() as etl_tm
from episode_unlock_success a
inner join dim.dim_user_account_view b on a.user_id=b.user_id
group by 1,2,3,4,5,6  ,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23;