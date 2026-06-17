delete from ads.ads_bi_click_task_group_info_mid where dt>=date_sub('${date_var}',interval 1 day) and dt<= '${date_var}';
insert into ads.ads_bi_click_task_group_info_mid
select dt,user_id,platform,create_time as reg_tm,
       case when is_reward_show=1 and is_start_click=1 then '启动并且点击任务'
            when is_reward_show=1 and is_start_click=0 then '进入任务中心未点击观剧'
       else '其他人群' end as group_name,
       now() as etl_tm
from(
    select a.dt ,a.platform,a.user_id,a.create_time,
           max(if(event_name='task_click' and task_name='watch_drama',1,0)) is_start_click,
           max(if(event_name='reward_show',1,0)) is_reward_show
    from  dim.dim_user_account_view a
    left join (
        select dt,user_id,event_name,cast(parse_json(event_extra) -> 'task_name' as string) as task_name,server_time
        from dwd.dwd_flow_app_event_all_view
        where dt>=date_sub('${date_var}',interval 1 day) and dt<='${date_var}' and event_name in('task_click','reward_show')
            and dt>='2025-07-07'
    ) b
    on a.user_id=b.user_id and b.server_time>=a.create_time and b.server_time<=hours_add(a.create_time,24)
    where a.dt>=date_sub('${date_var}',interval 1 day) and a.dt<= '${date_var}'
          and a.dt>='2025-07-07' -- 从7.7开始跑数
    group by 1,2,3,4
)t1;