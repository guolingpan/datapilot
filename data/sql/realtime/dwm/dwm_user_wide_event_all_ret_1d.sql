insert overwrite dwm.dwm_user_wide_event_all_ret_1d partition (dt='${date_var}')
with a as (-- 要先去重
    select dt, user_id, server_time, rn
    from(
        select dt,user_id,server_time,
               row_number() over(partition by dt,event_id,event_name order by server_time desc) rn
        from dwd.dwd_flow_app_event_all_view
        where dt='${date_var}' and user_id is not null
    ) a1
    where rn=1
)
select dt,user_id,min(server_time) as fst_tm,max(server_time) as lst_tm,now() as etl_tm
from a
group by 1,2;