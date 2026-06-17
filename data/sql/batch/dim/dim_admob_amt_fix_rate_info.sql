

with ad_revenue as (-- 要先去重
    select dt,user_id,event_extra,u_country_code,app_version
    from(
            select a.dt, a.user_id,a.event_extra,u_country_code,app_version,
                   row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,sort_field ) rn
            from dwd.dwd_flow_app_event_all_user a
            where a.dt='${date_var}'
              and a.event_name in ('ad_revenue') and a.u_device_id is not null
            -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
        ) distinct_t1
    where rn=1
)

insert overwrite table dim.dim_admob_amt_fix_rate_info  PARTITION(dt='${date_var}')

select /*+ REPARTITION(3) */ a.country_code
     ,a.ad_unit
     ,COALESCE(admob_real_amt/ad_amt,1) rate
     ,current_timestamp()as etl_tm
from
    (

--  业务库 admob广告收益 ---
        SELECT dt,country as country_code,ad_unit, sum(estimated_earnings) as admob_real_amt
        FROM   dwd.dwd_ad_mg_admob_income_view
        where dt  = '${date_var}'
        group by dt,country,ad_unit
    ) a
        inner join
    (  select
           a.dt
            ,u_country_code as country_code
            ,get_json_object(a.event_extra,"$.ad_unit_id")       ad_unit
            ,sum( if(app_version in ('1.0.9','1.1.0'), get_json_object(a.event_extra,"$.ecpm")/1000000, get_json_object(a.event_extra,"$.ecpm") ))    ad_amt        
       from ad_revenue a
       where a.dt  =  '${date_var}'
       group by a.dt
              ,u_country_code
              ,get_json_object(a.event_extra,"$.ad_unit_id")
    ) b on a.dt = b.dt and a.country_code= b.country_code and a.ad_unit = b.ad_unit;