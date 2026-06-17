
 
	 

	 
   
  
 insert overwrite dws.`dws_user_wide_active_td`  partition(dt='${date_var}')   
 select 
  dt ,
user_id,
platform,
os_version,
sys_language,
country_code ,
app_language,
app_version,
model,
reg_tm,
reg_days,
 lst_active_tm,
 etl_tm 
 from (
select 
'${date_var}' as dt ,
user_id,
platform,
os_version,
sys_language,
country_code ,
app_language,
app_version,
model,
reg_tm,
reg_days,
 lst_active_tm,
now() as etl_tm ,
row_number()over(partition by a.user_id order by a.lst_active_tm desc ) as rank_desc 
from 
( 
-- ----历史的数据--------------
select 
user_id,
platform,
os_version,
sys_language,
country_code ,
app_language,
app_version,
model,
reg_tm,
reg_days,
 lst_active_tm
 from dws.`dws_user_wide_active_td`  where dt=date_sub('${date_var}',interval 1 day)
union all 
-- ---------T-1的数据 --------------
select 
user_id,
platform,
os_version,
sys_language,
country_code ,
app_language,
app_version,
  model,
reg_tm,
reg_days,
 lst_tm
from  dwm.`dwm_user_wide_active_1d`  where dt='${date_var}'
) a   
) b 
 where rank_desc=1
 
 

 
 
 
 
/*
 -- ------------ 初始化的脚本 -----------------------
insert overwrite dws.`dws_user_wide_active_td`  partition(dt='2025-05-20')  
select 
'2025-05-20' as dt ,
user_id,
platform,
os_version,
sys_language,
country_code ,
app_language,
app_version,
model,
reg_tm,
reg_days,
 lst_active_tm,
now() as etl_tm from (
--  初始化数据
select 
user_id,
platform,
os_version,
sys_language,
country_code ,
app_language,
app_version,
model,
reg_tm,
reg_days,
lst_tm as lst_active_tm,
row_number()over(partition by user_id order by dt desc ) as rank_desc
from 
dwm.dwm_user_wide_active_1d_new where dt <='2025-05-20'
) a 
where rank_desc=1 
 

 
 
 
 

	 insert overwrite dws.`dws_user_wide_active_td`  partition(dt='${date_var}')  
	select 
'${date_var}' as dt ,
	user_id,
	platform,
	os_version,
	sys_language,
	country_code ,
	app_language,
	app_version,
	model,
	reg_tm,
	reg_days,
	 lst_active_tm,
	now() as etl_tm 
	from 
	( 
	-- ----历史的数据--------------
	select 
	user_id,
	platform,
	os_version,
	sys_language,
	country_code ,
	app_language,
	app_version,
	model,
	reg_tm,
	reg_days,
	 lst_active_tm
	 from dws.`dws_user_wide_active_td`  where dt=date_sub('${date_var}',interval 1 day)
	union all 
	-- ---------T-1的数据 --------------
	select 
	user_id,
	platform,
	os_version,
	sys_language,
	country_code ,
	app_language,
	app_version,
	null as model,
	reg_tm,
	reg_days,
	 lst_tm
	from  dwm.`dwm_user_wide_active_1d`  where dt='${date_var}'
	) a 
	qualify row_number()over(partition by a.user_id order by a.lst_active_tm desc ) =1

 
 
 
 
 
 
 
 
 */
 
  