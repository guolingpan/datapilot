-- CREATE TABLE ads.ads_bi_short_play_ranking_3d (
--   `dt` date NOT NULL COMMENT "日期",
--   `short_play_id` int(11) NOT NULL COMMENT "自增的主键id，物理意义上的short_play_id",
--   `language_code` varchar(65533) NOT NULL COMMENT "语言",
--   `short_play_code` int(11) NULL COMMENT "短剧编码，长码",
--   `bestselling_amount` decimal(20, 6) NULL COMMENT "畅销版-收入",
--   `hitshow_uv` int(11) NULL COMMENT "热播版-播放Uv",
--   `newshort_amount` decimal(20, 6) NULL COMMENT "新剧版-累计收入",
--   `newshort_days` int(11) NULL COMMENT "上线天数",
--   `member_amount` decimal(20, 6) NULL COMMENT "会员热播版-累加会员分摊（不含首开）",
--   `id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT "自增id",
--   `etl_tm` datetime NULL COMMENT "清洗时间"
-- ) ENGINE=OLAP
-- PRIMARY KEY(`dt`, `short_play_id`, `language_code`)
-- COMMENT "短剧聚合排行榜(3天)"
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(`short_play_id`) BUCKETS 1
-- PROPERTIES (
-- "compression" = "LZ4",
-- "enable_persistent_index" = "false",
-- "fast_schema_evolution" = "true",
-- "replicated_storage" = "true"
-- );

insert into   ads.ads_bi_short_play_ranking_3d (dt, short_play_id, language_code, short_play_code,bestselling_amount,hitshow_uv,newshort_amount,newshort_days,member_amount,etl_tm)
with  base_data as (
    select dt ,short_play_code,sum(pay_amt) pay_amt,sum(hitshow_uv) hitshow_uv,sum(member_amount) as member_amount

    from (

--   订阅收入 --
             select
                 a.dt
                  ,a.short_play_code
                  ,sum(a.pay_amt)  pay_amt
                  ,0  as hitshow_uv
                  ,0 as member_amount
             from  dwm.dwm_trade_user_subscribe_1d  a
             where a.dt >= date_add('${date_var}',-3) and a.dt<='${date_var}'  and  status in (1,2,5)
             group by 1,2
             union all
             select --  内购-------------
                 dt
                  ,b.short_play_code
                  ,sum(a.pay_amt)  pay_amt
                  ,0  as hitshow_uv
                  ,0 as member_amount
             from  dwm.dwm_trade_user_order_1d  a
                       left join
                   dim.dim_short_play_id_info b on a.short_play_id=b.short_play_id
             where a.dt >= date_add('${date_var}',-3) and a.dt<='${date_var}'  and   order_status in (2,5)
             group by 1,2
             union all
-- --------------播放 ------------
             select dt ,short_play_code,
                 0 as pay_amt
                  ,count(distinct user_id) as hitshow_uv
                  ,0 as member_amount
             from dwm.dwm_watch_user_reel_play_1d a
             where a.dt >= date_add('${date_var}',-3) and a.dt<='${date_var}'
             group by 1,2
             union all
             -- ----------会员分摊收入 ------------
             select dt , short_play_code  ,0,0,sum(member_amount) member_amount
             from
                 ads.ads_wide_short_play_member_amt_1d
             where dt >= date_add('${date_var}',-3) and dt<='${date_var}'
             group by 1 ,2

         )  a
    where short_play_code is not null
    group by 1,2

)

select
    dt ,
    short_play_id,
    language_code,
    short_play_code,
    bestselling_amount,
    hitshow_uv,
    newshort_amount,
    newshort_days,
    member_amount,
    -- 自增Id
    etl_tm
from (
         select  '${date_var}' as dt ,
                 b.short_play_id,
                 b.fst_language_code as language_code,
                 a.short_play_code,
                 sum(a.pay_amt) as bestselling_amount,
                 sum(a.hitshow_uv) hitshow_uv,
                 sum(a.pay_amt) as newshort_amount,
                 datediff('${date_var}',date(b.origin_release_time))  as newshort_days,
                 sum(a.member_amount) as member_amount,
                 -- 自增Id
                 now() as etl_tm
         from base_data  a
                  left join
              dim.dim_short_play_id_info b on a.short_play_code=b.short_play_code
         group by 1,2,3,4,8
     )  a
where short_play_id is not null and language_code is not null;