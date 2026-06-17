
insert overwrite  ads.ads_bi_abtest_data_1h partition(dt='${date_var}')  
with base_data as (

select a.dt,a.strategy_id,a.short_play_code,b.user_id
 from (
select a.dt,a.strategy_id,b.short_play_code,a.user_id
from 
(
select -- -----------ab测试策略Id----------
dt,
cast(parse_json(event_extra) -> 'strategyId' as int) as strategy_id,
cast(parse_json(event_extra) -> 'shortPlayId' as int) as short_play_id,
user_id
from  dwd.dwd_flow_server_event_view 
where dt ='${date_var}'
) a 
left join 
dim.dim_short_play_id_info b 
on a.short_play_id=b.short_play_id 
group by 1,2,3,4
) a 
 left join 
 (
select 
dt,  -- ------------剧曝光--------------
user_id,
cast(parse_json(event_extra) -> 'reel_id' as int) as short_play_code
from 
dwd.dwd_flow_app_event_all_view
where dt='${date_var}' and event_name='reel_show' 
group by 1 ,2,3
)  b 
on a.dt=b.dt and a.user_id=b.user_id and a.short_play_code=b.short_play_code

) 

select a.dt,a.strategy_id,ifnull(count(distinct a.user_id),0) as show_unt,ifnull(count(distinct b.user_id),0) as click_unt,now() as etl_tm
from 
base_data a 
left join  -- --------点击数据---------------
(select  dt ,user_id,short_play_code from  dwm.dwm_watch_user_enter_reel_play_1d where dt='${date_var}' group by 1,2,3 ) b 
on a.dt =b.dt  and   a.user_id=b.user_id and a.short_play_code=b.short_play_code
group by 1,2

