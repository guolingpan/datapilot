




SET enable_spill = true;

-- ------------------------------
set query_timeout = 900;

  insert overwrite dwm.`dwm_watch_user_play_time_real_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
select dt,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,
       short_play_code,episode,scene,page_from,lock_begin)) as md5_key,
       platform,os_version,sys_language,app_language,country_code,app_version,short_play_code,episode,scene,
       page_from,lock_begin,
	   reg_tm,reg_days,reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,
       watch_cnt,
       watch_times,
       max_seconds,
       min_seconds,
       eff_watch_cnt,
       eff_watch_times,
       fst_watch_tm,
       lst_watch_tm,
       now() as etl_tm --  清洗时间
from(

select     a.dt,
           b.user_id,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           a.short_play_code,
           a.episode,
           a.scene,
           a.page_from,
           a.lock_begin,
           b.create_time as reg_tm,
           datediff(a.dt,date(b.create_time)) as reg_days,
           b.device_id as reg_device_id,
           b.country_code as reg_country_code,
           b.platform as reg_platform,
           b.short_play_id as fst_unlock_sp_id,
           count(1) as  watch_cnt,-- 观看次数
           sum(seconds) watch_times, --总观看时长
           max(seconds) max_seconds,  --最长的一次观看时长
           min(if(seconds > 0,seconds,null)) min_seconds,  --最短的一次观看时长
           count(if(seconds>=5,1,null)) as eff_watch_cnt ,-- 有效观看次数
           sum(if(seconds>=5,seconds,0)) eff_watch_times, --有效观看时长
           min(server_time) as fst_watch_tm , --  当天首次观看时间
           max(server_time) as lst_watch_tm   -- 当天末次观看时间
    from
	(select * from  dwm.`dwm_watch_user_play_time_real_1d_mid_mod0` where (dt='${date_var}' and dt<='2026-02-02') or (dt='${date_var}' and dt>'2026-02-02' and seconds<=3600*24)
	union all
	select * from  dwm.`dwm_watch_user_play_time_real_1d_mid_mod1` 	where (dt='${date_var}' and dt<='2026-02-02') or (dt='${date_var}' and dt>'2026-02-02' and seconds<=3600*24)
	    )  a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id

group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
) v
  ;




/*

CREATE TABLE `dwm_watch_user_play_time_real_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` tinyint(4) NULL COMMENT "手机系统（1:android,2:ios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
  `short_play_code` int(11) NULL COMMENT "剧code,传剧关联的id",
  `episode` int(11) NULL COMMENT "剧集（表示第几集）,传入当前剧集数",
  `scene` varchar(65533) NULL COMMENT "播放场景",
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` int(11) NULL COMMENT "广告解锁留存天数（针对注册的日期）可以用来判断是否是新老用户",
  `watch_cnt` bigint(20) NULL COMMENT "观看次数",
  `watch_times` bigint(20) NULL COMMENT "观看时长",

  `max_watch_times` bigint(20) NULL COMMENT "最长的一次观看时长",
  `min_watch_times` bigint(20) NULL COMMENT "最短的一次观看时长",

  `eff_watch_cnt` bigint(20) NULL COMMENT "有效观看次数",
  `eff_watch_times` bigint(20) NULL COMMENT "有效观看时长",
  `fst_tm` datetime NULL COMMENT "当天首次观看时间",
  `lst_tm` datetime NULL COMMENT "当天末次观看时间",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "用户观看剧集play_time_real 轻度汇总表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 3
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "true",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);

*/
