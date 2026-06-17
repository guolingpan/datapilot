/*
CREATE TABLE ads.ads_bi_short_play_csum_info (
  `dt` date NOT NULL COMMENT "日期",
  `short_play_id` bigint(20) NOT NULL COMMENT "短剧Id",
  `language_code` string not NULL COMMENT "短剧语言",
  `country_code` string not NULL COMMENT "国家",
  `csum_amt` int(20) NULL COMMENT "消耗coin金币数量",
  `id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT "自增id",
   etl_tm datetime comment '清洗时间',
   `cost_amt` double NULL COMMENT "广告消耗金额"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `short_play_id`, `language_code`,`country_code`)
COMMENT "剧集金币消耗表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`short_play_id`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true"
);


insert overwrite ads.ads_bi_short_play_csum_info partition(dt='${date_var}') (dt,short_play_id,language_code,country_code,csum_amt,cost_amt,etl_tm)
select '${date_var}' as dt,coalesce(a.short_play_id,b.short_play_id) as short_play_id,coalesce(a.language_code,b.language_code) as language_code,coalesce(a.country_code,b.country_code) as country_code,
       if(a.csum_amt is null, 0, a.csum_amt) as csum_amt, if(b.cost_amt is null, 0, b.cost_amt) as cost_amt, now() as etl_tm
from
    (select unlock.short_play_id, bonus.language_code, bonus.country_code, sum(bonus.bonus) as csum_amt
    from dwd.dwd_csum_bs_drama_unlock_view unlock
    left join dwd.dwd_grant_bs_bonus_record_view bonus
    on unlock.drama_id  = bonus.business_id   and unlock.user_id = bonus.user_id
    where unlock.unlock_method = 2  and bonus.gold_type = 1 and bonus.source = 11 and dt = '${date_var}'
    group by unlock.dt,unlock.short_play_id, bonus.language_code, bonus.country_code) a
    full outer join
    (select short_play_id,app_language as language_code,country_code, sum(cost_amt) as cost_amt from dwm.dwm_ad_advert_place_cost_1d where dt = '${date_var}' group by 1,2,3) b
    on a.short_play_id = b.short_play_id and a.language_code = b.language_code and a.country_code = b.country_code
where coalesce(a.short_play_id,b.short_play_id) is not null
  and coalesce(a.language_code,b.language_code) is not null
  and coalesce(a.country_code,b.country_code) is not null
  
  */
  
  
  
  --   2025-07-15修改 ---------------
  
  insert overwrite ads.ads_bi_short_play_csum_info partition(dt='${date_var}') (dt,short_play_id,language_code,country_code,csum_amt,cost_amt,etl_tm)
select '${date_var}' as dt,coalesce(a.short_play_id,b.short_play_id) as short_play_id,coalesce(a.language_code,b.language_code) as language_code,coalesce(a.country_code,b.country_code) as country_code,
       if(a.csum_amt is null, 0, a.csum_amt) as csum_amt, if(b.cost_amt is null, 0, b.cost_amt) as cost_amt, now() as etl_tm
from
    (select unlock.short_play_id, bonus.language_code, bonus.country_code, sum(bonus.bonus) as csum_amt
    from dwd.dwd_csum_bs_drama_unlock_view unlock
    left join dwd.dwd_grant_bs_bonus_record_view bonus
    on unlock.drama_id  = bonus.business_id   and unlock.user_id = bonus.user_id
    where unlock.unlock_method = 2  and bonus.gold_type = 1 and bonus.source = 11 and dt = '${date_var}'
    group by unlock.dt,unlock.short_play_id, bonus.language_code, bonus.country_code) a
    full outer join--  获取短剧语言----
    ( select a.short_play_id,b.fst_language_code as language_code,a.country_code, sum(a.cost_amt) as cost_amt 
	from dwm.dwm_ad_advert_place_cost_1d a 
  left join dim.dim_short_play_id_info b 
  on a.short_play_id=b.short_play_id
	where a.dt = '${date_var}'group by 1,2,3 ) b
    on a.short_play_id = b.short_play_id and a.language_code = b.language_code and a.country_code = b.country_code
where coalesce(a.short_play_id,b.short_play_id) is not null
  and coalesce(a.language_code,b.language_code) is not null
  and coalesce(a.country_code,b.country_code) is not null