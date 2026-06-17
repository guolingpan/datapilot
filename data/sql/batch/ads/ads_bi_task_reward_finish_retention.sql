insert overwrite table ads.ads_bi_task_reward_finish_retention partition(dt)
select e.event_name,e.user_type,e.platform,e.country_code,app_version,
       bitmap_agg(e.user_id) as do_unt,
       bitmap_agg(if(date_diff(f.dt,e.dt)=1,f.user_id,null)) as retention1,
       bitmap_agg(if(date_diff(f.dt,e.dt)=3,f.user_id,null)) as retention3,
       bitmap_agg(if(date_diff(f.dt,e.dt)=5,f.user_id,null)) as retention5,
       bitmap_agg(if(date_diff(f.dt,e.dt)=7,f.user_id,null)) as retention7,
       bitmap_agg(if(date_diff(f.dt,e.dt)=15,f.user_id,null)) as retention15,
       bitmap_agg(if(date_diff(f.dt,e.dt)=30,f.user_id,null)) as retention30,
       current_timestamp() as etl_tm,
       e.dt
from(
    select dt,event_name,user_id,user_type,platform,country_code,app_version
    from(
    select dt,'reward_show' as event_name,user_id,
           cast(if(reg_days=0,1,2) as int) as user_type,
           case when platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
           nvl(country_code,'other') as country_code,
           nvl(app_version,'other') as app_version
    from dwm.dwm_inter_user_reward_show_1d a
    where dt>=date_sub('${date_var}',30) and dt<='${date_var}'
    union all
    select dt,'task_finish' as event_name,user_id,
           cast(if(reg_days=0,1,2) as int) as user_type,
           case when platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
           nvl(country_code,'other') as country_code,
           nvl(app_version,'other') as app_version
    from dwm.dwm_inter_user_task_finish_1d a
    where dt>=date_sub('${date_var}',30) and dt<='${date_var}'
	
	   union all --  新增事件 ---
    select dt,'check_in_click' as event_name,user_id,
           cast(if(reg_days=0,1,2) as int) as user_type,
           case when platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
           nvl(country_code,'other') as country_code,
           nvl(app_version,'other') as app_version
    from dwm.dwm_inter_user_check_in_click_1d  a
    where dt>=date_sub('${date_var}',30) and dt<='${date_var}'
        union all -- 新增
    select dt,'task_click' as event_name,user_id,
           cast(if(reg_days=0,1,2) as int) as user_type,
           case when platform= 1 then 'android' when a.platform= 2 then 'ios' else 'other' end as platform,
           nvl(country_code,'other') as country_code,
           nvl(app_version,'other') as app_version
    from dwm.dwm_inter_user_task_click_1d a
    where dt>=date_sub('${date_var}',30) and dt<='${date_var}'
    )t1
    group by 1,2,3,4,5,6,7
)e left join(
    select dt,user_id
    from dwm.dwm_user_wide_active_1d
    where dt>=date_sub('${date_var}',30) and dt<='${date_var}'
        and event_name in('app_start','app_launch','interactive')
    group by 1,2
) f on e.user_id=f.user_id and e.dt<=f.dt
group by 1,2,3,4,5,e.dt;


