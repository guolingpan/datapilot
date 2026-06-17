/*CREATE TABLE ads.ads_bi_short_play_exposure_3d (
  `dt` date NOT NULL COMMENT "日期",
  `short_play_id` int(11) NOT NULL COMMENT "自增的主键id，物理意义上的short_play_id ",
  `language_code` varchar(65533) NOT NULL COMMENT "语言",
  `short_play_code` varchar(65533) NULL COMMENT "短剧id",
  `short_play_name` varchar(65533) NULL COMMENT "短剧名称",
  `short_play_type` string NULL COMMENT "短剧类型 1-自制剧 2-解说剧 3-翻译剧 ,4-字幕剧，5-版权剧，6-测试剧",
  `total_episodes` int(11) NULL COMMENT "总集数",
  `pub_time` datetime NULL COMMENT "上线时间",
  `reel_show_cnt` int(11) NULL COMMENT "3日该剧展示用户数和3日交活用户数交集去重",
  `interactive_cnt` int(11) NULL COMMENT "3日交活用户数去重",
  `rate` double NULL COMMENT "三日日活覆盖率%",
  `reel_show_cnt7` int(11) NULL COMMENT "3日该剧展示用户数和7日交活用户数交集去重",
  `interactive_cnt7` int(11) NULL COMMENT "7日交活用户数去重",
  `rate7` double NULL COMMENT "三日日活覆盖率%",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `short_play_id`, `language_code`)
COMMENT "短剧曝光信息表"
DISTRIBUTED BY HASH(`short_play_id`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "true",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3",
"storage_medium" = "SSD"
);*/

insert into ads.ads_bi_short_play_exposure_3d
with short_play_info as (
    select short_play_id,t.unnest as language_code,short_play_code,short_play_name,short_play_type,total_episodes,pub_time
    from dim.dim_short_play_id_info,unnest(language_code) as t where short_play_type <> 6
),
wide_active as (
    select distinct app_language as language_code, user_id from dwm.dwm_user_wide_active_1d
    where event_name in ('app_start','app_launch','interactive') and dt >= date_sub('${date_var}',interval 2 day ) and dt <= '${date_var}'
),
wide_active7 as (
    select distinct app_language as language_code, user_id from dwm.dwm_user_wide_active_1d
    where event_name in ('app_start','app_launch','interactive') and dt >= date_sub('${date_var}',interval 6 day ) and dt <= '${date_var}'
),
reel_show as (
--     select distinct short_play_code, app_language as language_code, user_id from dwm.dwm_flow_user_reel_show_1d
--     where dt >= date_sub('${date_var}',interval 2 day ) and dt <= '${date_var}'
    select a.* from (select distinct get_json_object(event_extra, 'reel_id') as short_play_code, app_language as language_code, user_id from dwd.dwd_flow_app_event_all_view
    where dt >= date_sub('${date_var}',interval 2 day ) and dt <= '${date_var}' and event_name = 'reel_show') a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
)
select '${date_var}' as dt,spi.short_play_id,spi.language_code,spi.short_play_code,spi.short_play_name,
       case spi.short_play_type when 1 then '自制剧' when 2 then '解说剧' when 3 then '翻译剧' when 4 then '字幕剧' when 5 then '版权剧' when 6 then '测试剧' when 7 then 'AI翻译剧' when 8 then '自制字幕翻译剧' when 9 then '自制配音翻译剧'
                                when 11 then 'AI-配音漫'
                                when 12 then 'AI-字幕漫' else '未知' end as short_play_type,
       spi.total_episodes,spi.pub_time,
       rwl.reel_show_cnt,rwl.active_unt,rwl.reel_show_cnt/rwl.active_unt * 100,now(),
       rwl7.reel_show_cnt7,rwl7.active_unt7,rwl7.reel_show_cnt7/rwl7.active_unt7 * 100
from short_play_info spi
         left join (
    select s.short_play_code,s.language_code,s.reel_show_cnt,act.active_unt
    from (
             select   b.short_play_code,b.language_code,count(distinct a.user_id) as reel_show_cnt
             from
                 wide_active a
                     inner join
                 reel_show b
                 on a.language_code=b.language_code and a.user_id=b.user_id
             group by 1 ,2
             order by 3 desc
         )  s
             left join
         (select  language_code,count(distinct user_id) active_unt from  wide_active group by 1 ) act
         on s.language_code =act.language_code

) rwl on spi.short_play_code = rwl.short_play_code and spi.language_code = rwl.language_code
         left join (
    select s.short_play_code,s.language_code,s.reel_show_cnt7,act.active_unt7
    from (
             select   b.short_play_code,b.language_code,count(distinct a.user_id) as reel_show_cnt7
             from
                 wide_active7 a
                     inner join
                 reel_show b
                 on a.language_code=b.language_code and a.user_id=b.user_id
             group by 1 ,2
             order by 3 desc
         )  s
             left join
         (select  language_code,count(distinct user_id) active_unt7 from  wide_active7 group by 1 ) act
         on s.language_code =act.language_code

) rwl7 on spi.short_play_code = rwl7.short_play_code and spi.language_code = rwl7.language_code
;