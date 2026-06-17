delete from ads.`ads_bi_user_event_data` where dt='${date_var}';

 insert into ads.`ads_bi_user_event_data`
select  a.dt ,a.event_name ,b.platform  ,b.country_code ,
c.cp_channel as channel ,
a.app_version,
if(b.user_id is not null ,1,0) as is_new_user, -- 1：新用户 用来筛选
count(distinct a.user_id) as active_unt,
count(distinct b.user_id) as active_new_unt,
now() as etl_tm 
from 
dwd.dwd_flow_app_event_all_view a 
left join 
dim.dim_user_account_view b 
on a.user_id=b.user_id and a.dt=b.dt 
left join 
(select user_id, cp_channel from dwd.dwd_ad_bs_ad_match_view  where is_stat_report=1 group by 1 ,2 ) c 
on b.user_id =c.user_id   
where a.dt='${date_var}'
group by 1,2,3,4,5,6,7;