
 
 insert into   ads.ads_bi_short_play_hot_1d (dt, short_play_id, language_code, play_cnt,play_cnt_diff,vip_income,etl_tm)
 select  a.dt ,
       b.short_play_id,
	   b.fst_language_code as language_code,
       sum(play_cnt),
	   sum(play_cnt_diff),
	   sum(vip_income) ,
	   now() as etl_tm 
 
 from (
 
 -- --------------播放 ------------
     select '${date_var}' as dt ,short_play_code,
      sum( if(dt='${date_var}',watch_cnt,null)) as play_cnt
	 ,abs(sum( if(dt='${date_var}',watch_cnt,null))-sum( if(dt=date_add('${date_var}',-1),watch_cnt,null))) as play_cnt_diff -- 今天减昨天的数据--
	 ,0 as vip_income
 from dwm.dwm_watch_user_reel_play_1d a
         where a.dt >= date_add('${date_var}',-1)  and a.dt<='${date_var}'
         group by 1,2	
			 union all 
			 -- ----------会员分摊收入 ------------
 select  dt , short_play_code  ,0,0,sum(member_amount) vip_income
     from 
     ads.ads_wide_short_play_member_amt_1d 
     where dt ='${date_var}'
     group by 1 ,2 
	 ) a 
	    left join 
    dim.dim_short_play_id_info b on a.short_play_code=b.short_play_code
	 where  b.short_play_id is not null 
	group by 1 ,2,3  ;
	
	
	
	
	
	/*
	
	
	CREATE TABLE ads.ads_bi_short_play_hot_1d (
  dt date NOT NULL COMMENT '统计日期：天 YYYY-MM-DD',
  short_play_id int(11) NOT NULL COMMENT '短剧ID',
  language_code varchar(32) COMMENT '语言',
  play_cnt int DEFAULT '0' COMMENT '短剧播放量',
  play_cnt_diff int DEFAULT '0' COMMENT '短剧播放量增长值（绝对新增）',
  vip_income decimal(20,6) DEFAULT '0.000000' COMMENT 'vip会员分摊收入',
   `id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT "自增id",
  etl_tm datetime   COMMENT '清洗时间'
  ) ENGINE=OLAP 
PRIMARY KEY(`dt`, `short_play_id`, `language_code`)
COMMENT "热门短剧表(每日Top榜)"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`short_play_id`) BUCKETS 1 
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);
 
 */