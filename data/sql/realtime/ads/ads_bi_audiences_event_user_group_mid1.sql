-- 首订订单单独处理,先过滤出受众并且有首订订单的用户
insert overwrite ads.ads_bi_audiences_event_user_group_mid1 partition (dt='${date_var}')
with sc as(
    select a.dt,coalesce(get_json_object(a.event_extra,'$.countryCode'),'') as country_code,
           coalesce(a.monetization_id,'') as monetization_id,coalesce(a.audience_id,'') as audience_id,a.user_id,
           min(a.event_time) as event_time
    from dwd.dwd_flow_app_audiences_event_view a
    where a.dt='${date_var}' and
          a.dt>='2025-07-02' and a.event_time>='2025-07-02 21:30:00'
    -- and a.monetization_id in(100292,100293,100294)
    group by 1,2,3,4,5
)
select dt,order_no,
       md5(concat_ws('_',country_code,reg_country_code,platform,monetization_id,audience_id,reg_dt,is_new,is_sub,user_id)) as md5_key,
       country_code,reg_country_code,platform,monetization_id,audience_id,reg_dt,is_new,is_sub,user_id,
       now() as etl_tm
from(
    select main.dt,
           main.country_code,
           acc.country_code as reg_country_code,
           acc.platform as platform,
           main.monetization_id,
           main.audience_id,
           date(acc.create_time) as reg_dt,
           if(datediff(main.dt,acc.dt)=0,'是','否') as is_new,
           if(sub.user_id is not null,'是','否') as is_sub,
           main.user_id,
           pay.order_no
    from sc main
    join (
        select dt,order_no,user_id,platform,country_code
        from dwd.dwd_trade_subscription_user_view
        where dt='${date_var}' and status in(1,2,5) and first_subscription = 1 -- 首订的订单
          and dt>='2025-07-02'  and create_time>='2025-07-02 21:30:00'
)pay on main.dt=pay.dt and main.user_id=pay.user_id
left join dim.dim_user_account_view acc on main.user_id=acc.user_id
left join(
    select sc.dt,sc.country_code,sc.monetization_id,sc.audience_id,sc.user_id
    from sc
    join dwd.dwd_trade_subscription_user_view su
    on su.status=1 and sc.event_time>=su.start_time and sc.event_time<=end_time and sc.user_id=su.user_id
    group by 1,2,3,4,5
) sub on main.dt=sub.dt and main.country_code=sub.country_code and main.monetization_id=sub.monetization_id
    and main.audience_id=sub.audience_id and main.user_id=sub.user_id
)t1;