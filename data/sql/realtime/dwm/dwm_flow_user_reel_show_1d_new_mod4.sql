 
 
SET enable_spill = true;

-- ------------------------------
set query_timeout = 900;

insert overwrite dwm.`dwm_flow_user_reel_show_1d_new` partition(dt='${date_var}',user_id_mod=4)  -- 表达式分区建表才支持 这种写法---
select dt,
       4 as user_id_mod,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,
short_play_code,scene,module_id,module_name,type,ab_test_id,level_type,level_num,position_id,resource_bit_id,
audiences_recommend_id,tab_id,tab_name)) as md5_key,
	   
       platform,os_version,sys_language,app_language,country_code,app_version,short_play_code,
       scene,module_id,module_name,type,ab_test_id,level_type,level_num,position_id,resource_bit_id,audiences_recommend_id,tab_id,tab_name,
	   reg_tm,reg_days,
	   reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,
       show_cnt,
       fst_tm,
       lst_tm,
       now() as etl_tm --  清洗时间
from(

select a.dt,
       b.user_id,
       a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
       a.short_play_code,
       a.scene,
       a.module_id,
       a.module_name,
       a.type,
       a.ab_test_id,
       a.level_type,
       a.level_num,
       a.position_id,
       a.resource_bit_id,
       a.audiences_recommend_id,
       a.tab_id,
       a.tab_name,
       b.create_time as reg_tm,
       datediff(a.dt,date(b.create_time)) as reg_days,
	   b.device_id as reg_device_id,
       b.country_code as reg_country_code,
       b.platform as reg_platform,
       b.short_play_id as fst_unlock_sp_id,
       count(1) as  show_cnt,-- 曝光次数
       min(server_time) as fst_tm , --  当天首次曝光时间
       max(server_time) as lst_tm   -- 当天末次曝光时间
    from dwm.dwm_flow_user_reel_show_1d_mid_mod4 a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
    where  a.dt='${date_var}'
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27
) v;