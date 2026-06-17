
with third_user as (-- 要先去重

    select a.dt,
           a.platform,
           a.user_id,
           a.event_id,
           a.event_name,
           a.os_version,
           a.sys_language,
           a.country_code,
           a.app_language,
           a.app_version,
           a.event_extra,
           a.server_time --  数据上报时间
    from (
             select a.dt,
                    a.platform,
                    a.user_id,
                    a.event_id,
                    a.event_name,
                    a.os_version,
                    a.sys_language,
                    a.country_code,
                    a.app_language,
                    a.app_version,
                    a.event_extra,
                    row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field )  as rk_desc,
                     a.server_time --  数据上报时间
             from dwd.dwd_flow_app_event_all_view  a
             where a.dt='${date_var}'
               and a.event_name in
                   ('third_party_payment_show','third_party_payment_click','third_party_payment_page_request','third_party_payment_page_show','third_party_payment_pay_now_click')
             -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
         ) a  where  a.rk_desc=1
)


insert overwrite table  test.`test_user_trade_third_party_payment_info_1d`  partition(dt='${date_var}')
select
    a.event_name,
    a.user_id,
    a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,

    get_json_object(a.event_extra,'$.scene') as scene,
    get_json_object(a.event_extra,'$.from') as page_from,
    cast(get_json_object(a.event_extra,'$.product_id') as int) as product_id,
    get_json_object(a.event_extra,'$.sku') as sku,
    get_json_object(a.event_extra,'$.template_id') as template_id,
    get_json_object(a.event_extra,'$.sort') as sort,
    get_json_object(a.event_extra,'$.payment_method') as payment_method,
    b.create_time as reg_tm, -- 用户注册时间
    datediff(a.dt,date(b.create_time)) as reg_days ,-- 活跃时间与注册时间差
    b.device_id as reg_device_id,
    b.country_code as reg_country_code,
    b.platform as reg_platform,
    b.short_play_id as fst_unlock_sp_id,
    cast(sum(get_json_object(a.event_extra,'$.amount')) as decimal(20,6)) as  pay_amt,  --
    count(1) as pay_cnt,
    min(a.server_time)  as fst_tm,
    max(a.server_time)  as lst_tm,
    now() as etl_tm
from  third_user a
          left outer join
      --  关联账户表---
          ods.ods_bs_user b
      on a.user_id=  b.user_id
where a.dt='${date_var}'  and a.user_id !=0
group by a.event_name,
    a.user_id,
    a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
    get_json_object(a.event_extra,'$.scene'),
    get_json_object(a.event_extra,'$.from'),
    cast(get_json_object(a.event_extra,'$.product_id') as int),
    get_json_object(a.event_extra,'$.sku'),
    get_json_object(a.event_extra,'$.template_id'),
    get_json_object(a.event_extra,'$.sort'),
    get_json_object(a.event_extra,'$.payment_method'),
    b.create_time,
    datediff(a.dt,date(b.create_time)),
    b.device_id,
    b.country_code,
    b.platform,
    b.short_play_id