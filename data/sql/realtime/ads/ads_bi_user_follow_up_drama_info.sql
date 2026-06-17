delete from ads.ads_bi_user_follow_up_drama_info where dt>=date_add('${date_var}',-2) and dt<='${date_var}';
insert into  ads.`ads_bi_user_follow_up_drama_info`
with base_views as (
    -- 从7号记录中，选出每个剧和对应的观看用户
 select dt,user_id,app_language,short_play_code as base_code from 
 dwm.dwm_watch_user_play_time_real_1d
  where  dt>=date_add('${date_var}',-2) and dt<='${date_var}'
  and scene ='immersion'
  and eff_watch_cnt>0 --  播放时长>=5s 
  -- and short_play_code in ( 100922 , 7386337)
 group by 1,2,3,4
),
other_views as (
    -- 对于base_views中的每个用户，查询他们从7号到9号期间观看的剧，
    -- 排除用户在7号所观看的base_code。
    select bv.dt,bv.base_code, bv.app_language,wh.user_id, wh.short_play_code as other_code
    from base_views bv
  inner  join  dwm.dwm_watch_user_play_time_real_1d wh 
      on wh.user_id = bv.user_id
    where wh.dt >=date_add('${date_var}',-2) and  wh.dt<=date_add('${date_var}',2)
         and  wh.dt>=bv.dt and wh.dt<=date_add(bv.dt,2) -- 时间要在3天内
    and scene ='immersion'
	and wh.eff_watch_cnt>0   --  播放时长>=5s的用
      and wh.short_play_code <> bv.base_code 
	  
),

ranked_results as (
    -- 使用窗口函数对每个 base_code 下按 watch_unt 降序排名。
    select  
	  dt,
	  app_language,
      base_code, 
      other_code, 
      watch_unt,
      row_number() over (partition by dt,base_code,app_language order by watch_unt desc) as rn
    from 
(    -- 按 base_code 和 other_code 组合聚合，统计不同观看用户的数量。
    select dt,base_code, other_code,app_language, count(distinct user_id) as watch_unt
    from other_views
    group by 1,2,3 ,4) a 
),

results as (
-- 最终只选出每个base_code 中排名前三（rn<=3）的other_code及其观看人数
select dt, base_code as short_play_code ,app_language,
      sum(case when rn=1 then   other_code end) as short_play_1st, 
      sum(case when rn=1 then  watch_unt end) as watch_unt_1st,
      sum(case when rn=2 then   other_code end) as short_play_2nd, 
      sum(case when rn=2 then  watch_unt end) as watch_unt_2nd,
      sum(case when rn=3 then   other_code end) as short_play_3rd, 
      sum(case when rn=3 then  watch_unt end) as watch_unt_3rd
  from ranked_results
where rn <= 3
group by 1,2 ,3
) 
,
ad_cost_amt as (

 --  投放数据 
 select dt,short_play_code,app_language,sum(cost_amt) as cost_amt from dwm.dwm_ad_advert_place_cost_1d
 where 
  dt>=date_add('${date_var}',-2) and dt<='${date_var}'
 and short_play_id is not null  
 group by 1 ,2,3
 )  

select 
a.dt,
a.short_play_code,
a.app_language,
b.short_play_name,b.short_play_name_alias,b.short_play_type,
b.language_code,
b.pub_time,

a.cost_amt,
a.watch_unt, 
a.short_play_1st ,
a.watch_unt_1st,
a.short_play_2nd ,
a.watch_unt_2nd,
a.short_play_3rd, 
a.watch_unt_3rd,
a.etl_tm   
from 
( 
 -- 短剧信息 作为主表 
select 
coalesce(sp.dt,wt.dt,rl.dt,ad.dt) as dt ,
coalesce(sp.short_play_code,wt.base_code,rl.short_play_code,ad.short_play_code) as short_play_code,
ifnull(coalesce(wt.app_language,rl.app_language,ad.app_language),'other') as app_language,
sum(ad.cost_amt)              cost_amt,
sum(wt.watch_unt)         watch_unt, 
max(rl.short_play_1st) short_play_1st ,
sum(rl.watch_unt_1st)   watch_unt_1st,
max(rl.short_play_2nd)  short_play_2nd ,
sum(rl.watch_unt_2nd) watch_unt_2nd,
max(rl.short_play_3rd) short_play_3rd, 
sum(rl.watch_unt_3rd) watch_unt_3rd,
now() as etl_tm                 
 from  
 
 ( select  date(date_add('${date_var}',-2)) as dt,short_play_code
from  dim.dim_short_play_id_info  --  where short_play_code=107118
union all
select  date(date_add('${date_var}',-1)) as dt,short_play_code
from  dim.dim_short_play_id_info  -- where short_play_code=107118
union all 
select  date('${date_var}') as dt,short_play_code
from  dim.dim_short_play_id_info  -- where short_play_code=107118
) sp 

 full join 
 ( select dt,base_code,app_language,count(distinct user_id)  as watch_unt from base_views  group by 1,2,3 ) wt
 on sp.short_play_code=wt.base_code and sp.dt=wt.dt
 full join 
 results rl 
  on sp.short_play_code=rl.short_play_code and rl.dt=sp.dt and wt.app_language=rl.app_language
  full join 
 ad_cost_amt ad 
 on sp.short_play_code=ad.short_play_code and ad.dt=sp.dt and wt.app_language=ad.app_language
 group by 1,2,3
 order by 1,2,3
 )
  a 
  left join 
  dim.dim_short_play_id_info b 
  on a.short_play_code=b.short_play_code
 -- where a.short_play_code=107118 order by 1 



/* 旧脚本

with base_views as (
    -- 从7号记录中，选出每个剧和对应的观看用户
 select dt,user_id,short_play_code as base_code from 
 dwm.dwm_watch_user_play_time_real_1d
  where  dt>=date_add('${date_var}',-2) and dt<='${date_var}'
  and eff_watch_cnt>0 --  播放时长>=5s 
  -- and short_play_code in ( 100922 , 7386337)
 group by 1,2,3
),
other_views as (
    -- 对于base_views中的每个用户，查询他们从7号到9号期间观看的剧，
    -- 排除用户在7号所观看的base_code。
    select bv.dt,bv.base_code, wh.user_id, wh.short_play_code as other_code
    from base_views bv
  inner  join  dwm.dwm_watch_user_play_time_real_1d wh 
      on wh.user_id = bv.user_id
    where wh.dt >=date_add('${date_var}',-2) and  wh.dt<=date_add('${date_var}',2)
         and  wh.dt>=bv.dt and wh.dt<=date_add(bv.dt,2) -- 时间要在3天内 
	and wh.eff_watch_cnt>0   --  播放时长>=5s的用
      and wh.short_play_code <> bv.base_code
),

ranked_results as (
    -- 使用窗口函数对每个 base_code 下按 watch_unt 降序排名。
    select  
	  dt,
      base_code, 
      other_code, 
      watch_unt,
      row_number() over (partition by dt,base_code order by watch_unt desc) as rn
    from 
(    -- 按 base_code 和 other_code 组合聚合，统计不同观看用户的数量。
    select dt,base_code, other_code, count(distinct user_id) as watch_unt
    from other_views
    group by 1,2,3 ) a 
),

results as (
-- 最终只选出每个base_code 中排名前三（rn<=3）的other_code及其观看人数
select dt, base_code as short_play_code ,
      sum(case when rn=1 then   other_code end) as short_play_1st, 
      sum(case when rn=1 then  watch_unt end) as watch_unt_1st,
      sum(case when rn=2 then   other_code end) as short_play_2nd, 
      sum(case when rn=2 then  watch_unt end) as watch_unt_2nd,
      sum(case when rn=3 then   other_code end) as short_play_3rd, 
      sum(case when rn=3 then  watch_unt end) as watch_unt_3rd
  from ranked_results
where rn <= 3
group by 1,2 
) 
,
ad_cost_amt as (

 --  投放数据 
 select dt,short_play_code,app_language,sum(cost_amt) as cost_amt from dwm.dwm_ad_advert_place_cost_1d
 where 
  dt>=date_add('${date_var}',-2) and dt<='${date_var}'
 and short_play_id is not null  
 group by 1 ,2,3
 )  


 -- 短剧信息 作为主表 
select 
sp.dt,
sp.short_play_code,sp.short_play_name,sp.short_play_name_alias,sp.short_play_type,
sp.language_code,
sp.pub_time,
ad.cost_amt,
wt.watch_unt,
rl.short_play_1st, 
rl.watch_unt_1st,
rl.short_play_2nd, 
rl.watch_unt_2nd,
rl.short_play_3rd, 
rl.watch_unt_3rd,
now() as etl_tm
 from  
 
 ( select  date_add('${date_var}',-2) as dt,short_play_code,short_play_name,short_play_name_alias,short_play_type,language_code,pub_time
from  dim.dim_short_play_id_info 
union all
select  date_add('${date_var}',-1) as dt,short_play_code,short_play_name,short_play_name_alias,short_play_type,language_code,pub_time
from  dim.dim_short_play_id_info 
union all 
select  '${date_var}' as dt,short_play_code,short_play_name,short_play_name_alias,short_play_type,language_code,pub_time
from  dim.dim_short_play_id_info 
) sp 

 left join 
 ad_cost_amt ad 
 on sp.short_play_code=ad.short_play_code and ad.dt=sp.dt
 left join 
 ( select dt,base_code,count(distinct user_id)  as watch_unt from base_views  group by 1,2 ) wt
 on sp.short_play_code=wt.base_code and sp.dt=wt.dt
 left join 
 results rl 
  on sp.short_play_code=rl.short_play_code and rl.dt=sp.dt
  
  */