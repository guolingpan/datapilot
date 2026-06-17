

delete  from  ads.ads_bi_click_task_finish_data_1d where dt>=date_add('${date_var}',-1) and dt<='${date_var}';

insert into   ads.ads_bi_click_task_finish_data_1d
select 
a.dt ,ifnull(a.platform,0),
count(distinct a.user_id) as reg_unt ,
count(distinct if(event_name='reward_show' ,b.user_id,null)) as enter_task_page_unt ,
count(distinct if(event_name='task_click' and task_name='watch_drama',b.user_id,null)) as click_unt ,
count(distinct if(event_name='task_finish' and completion_progress=20,b.user_id,null)) as finish_1_unt ,
count(distinct if(event_name='task_finish' and completion_progress=120,b.user_id,null)) as finish_2_unt ,
count(distinct if(event_name='task_finish' and completion_progress=300,b.user_id,null)) as finish_3_unt ,
count(distinct if(event_name='task_finish' and completion_progress=480,b.user_id,null)) as finish_4_unt ,
count(distinct if(event_name='task_finish' and completion_progress=900,b.user_id,null)) as finish_5_unt ,
count(distinct if(event_name='task_finish' and completion_progress=1200,b.user_id,null)) as finish_6_unt ,
count(distinct if(event_name='task_finish' and completion_progress=1800,b.user_id,null)) as finish_7_unt ,
now() as etl_tm
from 
dim.dim_user_account_view a 
left join 
(
select dt,user_id,event_name,
 cast(parse_json(event_extra) -> 'task_name' as string) as task_name,
cast(parse_json(event_extra) -> 'completion_progress' as string) as completion_progress,
server_time
     from dwd.dwd_flow_app_event_all_view
        where dt>=date_add('${date_var}',-1) and dt<='${date_var}' and event_name in('task_click','task_finish','reward_show') 
    ) b 
    on a.user_id=b.user_id and b.server_time>=a.create_time and b.server_time<=hours_add(a.create_time,24)
    where a.dt>=date_add('${date_var}',-1) and a.dt<= '${date_var}' and a.dt>='2025-07-07'
    group  by 1,2 
;

      
 
 